@preconcurrency import AVFoundation
import Foundation
import Synchronization

public enum AcousticInstrumentID: String, CaseIterable, Sendable {
    case piano      // CC0 Versilian Upright Nr1 (pp) -> Velvet Felt Piano
    case pianoMF    // CC0 Versilian Upright Nr1 (mf) -> Expressive Open Piano Velocity Layer
    case vibe       // CC0 VCSL Soft-Mallet Vibraphone
    case marimba    // CC0 VCSL Yarn-Mallet Wooden Marimba (Yoshimura GREEN warmth)
    case harp       // CC0 Versilian Concert Harp
    case cello      // CC0 Versilian Cello Section (susvib)
    case violin     // CC0 Versilian Violin Section (susVib)
    case soloViolin // CC0 Versilian Solo Violin (Arco Vibrato, p)
    case flute      // CC0 Versilian Solo Flute (Expressive Vibrato)
    case clarinet   // CC0 Versilian Solo Clarinet (Soft Sustain)
    case trumpet    // CC0 Versilian Harmon-Mute Trumpet (Smoky Midnight Brass)
    case contrabass // CC0 Versilian Solo Contrabass (Pizzicato)
    case glass      // CC0 VCSL Bowed Vibraphone + Friction Wine Glasses
}

/// Immutable decoded 48 kHz stereo Int16 PCM zone for zero-allocation real-time playback (half the RAM of Float32, 96 dB dynamic range).
final class DecodedSampleZone: @unchecked Sendable {
    static let int16ToFloat: Float = 1.0 / 32767.0

    let midi: Int
    let frameCount: Int
    let left: [Int16]
    let right: [Int16]

    init(midi: Int, left: [Int16], right: [Int16]) {
        self.midi = midi
        self.frameCount = min(left.count, right.count)
        self.left = left
        self.right = right
    }

    @inline(__always)
    func sampleL(_ index: Int) -> Float {
        Float(left[index]) * Self.int16ToFloat
    }

    @inline(__always)
    func sampleR(_ index: Int) -> Float {
        Float(right[index]) * Self.int16ToFloat
    }
}

/// Our bundled CC0-1.0 Versilian Studios / VCSL multi-sampled acoustic library, decoded into 48 kHz stereo Int16.
///
/// Instruments are decoded on demand, per world: `prepare(for:)` runs off the audio thread (choosing a channel,
/// starting, switching movements) and decodes only what that world plays, so a phone playing Soft Light doesn't
/// hold the trumpet, marimba and contrabass. Only the drums and the rain bed (about 5 MB) are decoded up front. Once decoded, an instrument stays: its zone list is written once,
/// published with a release store, and never freed, so the audio thread can read it without locks.
/// Zero disk I/O or heap allocation ever happens on the audio thread.
final class StudioSampleBank: @unchecked Sendable {
    static let shared = StudioSampleBank()

    /// Immutable, write-once list of an instrument's zones (sorted by MIDI note).
    private final class ZoneList: @unchecked Sendable {
        let zones: [DecodedSampleZone]
        init(_ zones: [DecodedSampleZone]) { self.zones = zones }
    }

    private static let specs: [AcousticInstrumentID: (String, [Int])] = [
        .piano:      ("piano",      [36, 43, 48, 55, 60, 67, 72, 79, 84, 91]),
        .pianoMF:    ("piano_mf",   [36, 43, 48, 55, 60, 67, 72, 79, 84, 91]),
        .vibe:       ("vibe",       [41, 45, 48, 52, 55, 59, 62, 65, 69, 72, 76]),
        .marimba:    ("marimba",    [48, 55, 59, 65, 72, 79, 83]), // F5 dropped: the source recording is mostly sub-40 Hz rumble
        .harp:       ("harp",       [38, 45, 48, 52, 59, 62, 65, 69, 72, 76]),
        .cello:      ("cello",      [31, 38, 41, 45, 48, 52, 55, 62]),
        .violin:     ("violin",     [62, 66, 69, 72, 76, 79, 83, 86]),
        .soloViolin: ("soloviolin", [64, 67, 69, 72, 76, 79, 81, 84]),
        .flute:      ("flute",      [60, 64, 69, 72, 76, 81]),
        .clarinet:   ("clarinet",   [50, 53, 58, 62, 70, 74]),
        .trumpet:    ("trumpet",    [58, 60, 63, 68, 70, 74, 77, 81]),
        .contrabass: ("contrabass", [28, 31, 34, 36, 38, 40, 45, 52]),
        .glass:      ("glass",      [52, 55, 63, 66, 70, 74]),
    ]

    /// The instruments a world plays (its own voices plus the shared string layer).
    static func instruments(for mode: FocusSoundscape) -> [AcousticInstrumentID] {
        var set: [AcousticInstrumentID]
        switch mode {
        case .loops, .furniture, .gymnopedies, .gnossiennes, .sarabandes, .debussy, .faure, .scriabin:
            return [.piano, .pianoMF]  // solo piano: no string layer
        case .focus, .lateLight: set = [.harp, .piano, .vibe]
        case .creek:             set = [.flute, .harp, .marimba, .vibe]
        case .mossGarden:        set = [.clarinet, .glass, .piano, .vibe]
        case .soirDete:          set = [.clarinet, .flute, .harp, .piano, .soloViolin]
        case .pulse:             set = [.harp, .vibe, .soloViolin]
        case .rain:              set = [.glass, .harp, .vibe]
        case .drift:             set = [.glass, .piano, .soloViolin]
        case .still:             set = [.glass, .piano]
        case .dive:              set = [.glass, .piano, .vibe]  // plus the cello drone (below)
        case .groove:            set = [.contrabass, .harp, .vibe]
        case .velvet:            set = [.contrabass, .harp, .trumpet]
        case .nightDrive, .blackCircuit: set = [.harp, .piano]
        }
        if set.contains(.piano) { set.append(.pianoMF) }
        set.append(contentsOf: [.cello, .violin])
        return set
    }

    let samplesDir: URL?
    private let drumZones: [GrooveDrum: [DecodedSampleZone]]
    let rainBed: DecodedSampleZone?

    /// One slot per instrument, written once (before its bit is set in `loadedMask`) and never freed.
    private let table: UnsafeMutablePointer<Unmanaged<ZoneList>?>
    private let loadedMask = Atomic<Int>(0)
    private let loadLock = NSLock()
    private let zoneCount = Atomic<Int>(0)

    var loadedZoneCount: Int { zoneCount.load(ordering: .acquiring) }

    private init() {
        let count = AcousticInstrumentID.allCases.count
        table = UnsafeMutablePointer<Unmanaged<ZoneList>?>.allocate(capacity: count)
        table.initialize(repeating: nil, count: count)

        let fm = FileManager.default
        samplesDir = Self.candidateSampleDirectories().first {
            fm.fileExists(atPath: $0.appendingPathComponent("piano_60.m4a").path)
        }
        guard let samplesDir else {
            drumZones = [:]
            rainBed = nil
            return
        }

        let drumSpecs: [(GrooveDrum, [String])] = [
            (.kick,       ["drum_kick_a", "drum_kick_b"]),
            (.snare,      ["drum_snare_a", "drum_snare_b"]),
            (.ghostSnare, ["drum_ghost_a", "drum_ghost_b"]),
            (.rim,        ["drum_rim_a", "drum_rim_b"]),
            (.shaker,     ["drum_shaker_a", "drum_shaker_b"]),
            (.tightHat,   ["drum_hat_closed_a", "drum_hat_closed_b"]),
            (.openHat,    ["drum_hat_open_a", "drum_hat_open_b"]),
        ]
        let drumJobs = drumSpecs.flatMap { drum, names in names.enumerated().map { (drum, $0.offset, $0.element) } }
        final class DrumCollector: @unchecked Sendable {
            let lock = NSLock()
            var drums: [GrooveDrum: [(Int, DecodedSampleZone)]] = [:]
        }
        let collector = DrumCollector()
        DispatchQueue.concurrentPerform(iterations: drumJobs.count) { idx in
            let (drum, rr, name) = drumJobs[idx]
            if let zone = Self.decodeStereo48k(url: samplesDir.appendingPathComponent("\(name).m4a"), midi: drum.rawValue, trimLeadingSilence: true) {
                collector.lock.lock()
                collector.drums[drum, default: []].append((rr, zone))
                collector.lock.unlock()
            }
        }
        var sortedDrums: [GrooveDrum: [DecodedSampleZone]] = [:]
        for (k, pairs) in collector.drums {
            sortedDrums[k] = pairs.sorted { $0.0 < $1.0 }.map { $0.1 }
        }
        drumZones = sortedDrums
        rainBed = Self.decodeStereo48k(url: samplesDir.appendingPathComponent("rain_bed.m4a"), midi: 0, trimLeadingSilence: false)
        zoneCount.wrappingAdd(collector.drums.values.reduce(0) { $0 + $1.count }, ordering: .releasing)
    }

    var isAvailable: Bool { samplesDir != nil }

    /// Decodes what `mode` plays, if it isn't already. Blocking; call off the audio thread.
    func prepare(for mode: FocusSoundscape) {
        prepare(Self.instruments(for: mode))
    }

    /// Decodes every instrument (tests and benchmarks).
    func prepareAll() {
        prepare(AcousticInstrumentID.allCases)
    }

    func prepare(_ instruments: [AcousticInstrumentID]) {
        guard let samplesDir else { return }
        loadLock.lock()
        defer { loadLock.unlock() }
        let mask = loadedMask.load(ordering: .acquiring)
        let missing = instruments.filter { mask & (1 << Self.slot($0)) == 0 }
        guard !missing.isEmpty else { return }

        let jobs: [(AcousticInstrumentID, Int)] = missing.flatMap { inst in (Self.specs[inst]?.1 ?? []).map { (inst, $0) } }
        final class Collector: @unchecked Sendable {
            let lock = NSLock()
            var decoded: [AcousticInstrumentID: [DecodedSampleZone]] = [:]
        }
        let collector = Collector()
        DispatchQueue.concurrentPerform(iterations: jobs.count) { idx in
            let (inst, midi) = jobs[idx]
            guard let prefix = Self.specs[inst]?.0,
                  let zone = Self.decodeStereo48k(url: samplesDir.appendingPathComponent("\(prefix)_\(midi).m4a"), midi: midi) else { return }
            collector.lock.lock()
            collector.decoded[inst, default: []].append(zone)
            collector.lock.unlock()
        }

        var newMask = mask
        var added = 0
        for inst in Set(missing) {
            let zones = (collector.decoded[inst] ?? []).sorted { $0.midi < $1.midi }
            table[Self.slot(inst)] = Unmanaged.passRetained(ZoneList(zones))
            newMask |= 1 << Self.slot(inst)
            added += zones.count
        }
        zoneCount.wrappingAdd(added, ordering: .releasing)
        loadedMask.store(newMask, ordering: .releasing)
    }

    @inline(__always)
    private static func slot(_ inst: AcousticInstrumentID) -> Int {
        switch inst {
        case .piano: return 0
        case .pianoMF: return 1
        case .vibe: return 2
        case .marimba: return 3
        case .harp: return 4
        case .cello: return 5
        case .violin: return 6
        case .soloViolin: return 7
        case .flute: return 8
        case .clarinet: return 9
        case .trumpet: return 10
        case .contrabass: return 11
        case .glass: return 12
        }
    }

    @inline(__always)
    func drumZone(for drum: GrooveDrum, roundRobin: Int) -> DecodedSampleZone? {
        guard let list = drumZones[drum], !list.isEmpty else { return nil }
        return list[abs(roundRobin) % list.count]
    }

    /// Nearest decoded zone, or nil if the instrument hasn't been prepared (the note is skipped). Lock-free.
    @inline(__always)
    func nearestZone(instrument: AcousticInstrumentID, midi: Int) -> DecodedSampleZone? {
        let slot = Self.slot(instrument)
        guard loadedMask.load(ordering: .acquiring) & (1 << slot) != 0,
              let list = table[slot]?.takeUnretainedValue().zones, !list.isEmpty else { return nil }
        var best = list[0]
        var bestDist = abs(best.midi - midi)
        for z in list.dropFirst() {
            let d = abs(z.midi - midi)
            if d < bestDist {
                best = z
                bestDist = d
            }
        }
        return best
    }

    private static func candidateSampleDirectories() -> [URL] {
        var urls: [URL] = []
        if let res = Bundle.main.resourceURL {
            urls.append(res.appendingPathComponent("Samples", isDirectory: true))
        }
        #if SWIFT_PACKAGE
        if let mod = Bundle.module.resourceURL {
            urls.append(mod.appendingPathComponent("Samples", isDirectory: true))
            urls.append(mod)
        }
        #endif
        // Source-tree fallback for Xcode / CLI test runs
        let sourceDir = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Audio
            .deletingLastPathComponent() // AcousticCore
            .appendingPathComponent("Resources/Samples", isDirectory: true)
        urls.append(sourceDir)
        return urls
    }

    private static func decodeStereo48k(url: URL, midi: Int, trimLeadingSilence: Bool = false) -> DecodedSampleZone? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return autoreleasepool {
            do {
                let file = try AVAudioFile(forReading: url)
                let targetFmt = AVAudioFormat(standardFormatWithSampleRate: 48_000.0, channels: 2)!
                let srcFmt = file.processingFormat
                let estFrames = AVAudioFrameCount(max(1024, Int(Double(file.length) * (48_000.0 / max(1.0, srcFmt.sampleRate))) + 2048))

                guard let srcBuf = AVAudioPCMBuffer(pcmFormat: srcFmt, frameCapacity: AVAudioFrameCount(file.length) + 1024) else {
                    return nil
                }
                try file.read(into: srcBuf)

                let finalBuf: AVAudioPCMBuffer
                if srcFmt.sampleRate == 48_000.0 && srcFmt.channelCount == 2 && srcFmt.commonFormat == .pcmFormatFloat32 && !srcFmt.isInterleaved {
                    finalBuf = srcBuf
                } else {
                    guard let converter = AVAudioConverter(from: srcFmt, to: targetFmt),
                          let outBuf = AVAudioPCMBuffer(pcmFormat: targetFmt, frameCapacity: estFrames) else {
                        return nil
                    }
                    nonisolated(unsafe) var provided = false
                    var convError: NSError?
                    converter.convert(to: outBuf, error: &convError) { _, outStatus in
                        if provided {
                            outStatus.pointee = .endOfStream
                            return nil
                        }
                        provided = true
                        outStatus.pointee = .haveData
                        return srcBuf
                    }
                    if convError != nil || outBuf.frameLength == 0 { return nil }
                    finalBuf = outBuf
                }

                let frames = Int(finalBuf.frameLength)
                guard frames > 64, let chData = finalBuf.floatChannelData else { return nil }
                let srcL = chData[0]
                let srcR = chData[1]

                // Optional sub-millisecond onset alignment for drum one-shots (eliminates any AAC priming lag)
                var startIdx = 0
                if trimLeadingSilence {
                    for i in 0..<min(frames - 64, 4800) {
                        if max(abs(srcL[i]), abs(srcR[i])) >= 0.012 {
                            startIdx = max(0, i - 24) // 0.5 ms pre-roll
                            break
                        }
                    }
                }
                let outFrames = frames - startIdx
                guard outFrames > 64 else { return nil }
                var left = [Int16](repeating: 0, count: outFrames)
                var right = [Int16](repeating: 0, count: outFrames)
                for i in 0..<outFrames {
                    let s = startIdx + i
                    let clL = max(-1.0 as Float, min(1.0 as Float, srcL[s]))
                    let clR = max(-1.0 as Float, min(1.0 as Float, srcR[s]))
                    left[i] = Int16(clL * 32767.0)
                    right[i] = Int16(clR * 32767.0)
                }
                return DecodedSampleZone(midi: midi, left: left, right: right)
            } catch {
                return nil
            }
        }
    }
}

// MARK: - Zero-Allocation Hermite Cubic Multi-Sample Voice with Acoustic Felt Damper

struct AcousticSamplerVoice: @unchecked Sendable {
    var active: Bool = false
    var instrument: AcousticInstrumentID = .piano
    /// Share of the recording's own stereo image (0 = mono). Low piano notes are mono so the bass stays centered.
    var naturalWidth: Float = 0.55
    var isSustainedLayer: Bool = false
    private var zone: DecodedSampleZone?
    private var readPos: Double = 0
    private var rate: Double = 1.0
    private var age: Double = 0
    private var attackSec: Double = 0.004
    private var releaseAt: Double = 3.0
    private var releaseTau: Double = 1.2
    private var level: Float = 0
    private var panL: Float = 0.707
    private var panR: Float = 0.707
    private var lpL = CytomicSVF(cutoffHz: 4200, q: 0.707)
    private var lpR = CytomicSVF(cutoffHz: 4200, q: 0.707)
    private var bodyL = CytomicSVF(cutoffHz: 320, q: 1.1)
    private var bodyR = CytomicSVF(cutoffHz: 320, q: 1.1)
    private var feltWarmthMix: Float = 0.0

    /// How willing this voice is to be reused: free voices first, then the ones furthest into their fade-out,
    /// and only then the oldest still-held note.
    var stealScore: Double {
        guard active else { return .infinity }
        return age > releaseAt ? 1_000 + (age - releaseAt) / max(0.05, releaseTau) : age
    }

    mutating func trigger(
        bank: StudioSampleBank,
        instrument: AcousticInstrumentID,
        midi: Int,
        rootMidi: Int,
        velocity: Double,
        duration: Double,
        level: Double,
        pan: Double,
        feltMuffle: Bool = false,
        justSweeten: Bool = false,
        sustainedLayer: Bool = false,
        narrowLow: Bool = false,
        rng: inout FastNoiseRNG,
        sampleRate: Double = 48_000.0
    ) -> Bool {
        // Dual-velocity upright piano: whisper-intimate `pp` for felt/soft notes, rich woody `mf` for singing peaks
        let resolvedInst: AcousticInstrumentID = (instrument == .piano && !feltMuffle && velocity >= 0.76) ? .pianoMF : instrument
        guard let z = bank.nearestZone(instrument: resolvedInst, midi: midi) ?? bank.nearestZone(instrument: instrument, midi: midi) else {
            return false
        }
        self.zone = z
        self.instrument = instrument
        if instrument == .contrabass || ((instrument == .piano || instrument == .pianoMF) && midi < 50) {
            self.naturalWidth = 0.0
        } else if instrument == .soloViolin || instrument == .flute || instrument == .clarinet || instrument == .trumpet {
            self.naturalWidth = 0.38
        } else if narrowLow {
            // The repertoire worlds keep the piano's own stereo image modest and even across the keyboard
            self.naturalWidth = midi < 62 ? 0.32 : 0.45
        } else {
            self.naturalWidth = 0.55
        }
        self.isSustainedLayer = sustainedLayer
        self.active = true
        self.age = 0
        self.readPos = 0

        let zoneHz = 440.0 * pow(2.0, Double(z.midi - 69) / 12.0)
        let targetHz: Double
        if justSweeten {
            targetHz = AudioMath.justSweetenedHz(midi: midi, rootMidi: rootMidi, blend: 0.60)
        } else if instrument == .piano {
            targetHz = AudioMath.railsbackHz(midi: midi, stretchAmount: 0.85)
        } else {
            targetHz = 440.0 * pow(2.0, Double(midi - 69) / 12.0)
        }
        // Subtle ±1.2c organic tuning breath
        let drift = pow(2.0, ((rng.nextUnit() - 0.5) * 2.2) / 1200.0)
        self.rate = (targetHz * drift) / zoneHz

        switch instrument {
        case .piano, .pianoMF:
            self.attackSec = feltMuffle ? 0.008 : 0.004
            self.releaseAt = max(1.05, duration * 1.55)
            self.releaseTau = feltMuffle ? 1.65 : 1.30
            let cut = feltMuffle
                ? (1050.0 + velocity * 1950.0)  // Intimate Sakamoto / Nils Frahm velvet felt damper
                : (3100.0 + velocity * 4900.0)  // Luminous open upright
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            bodyL.reset(); bodyR.reset()
            bodyL.set(cutoffHz: 260.0, q: 1.05, sampleRate: sampleRate)
            bodyR.set(cutoffHz: 260.0, q: 1.05, sampleRate: sampleRate)
            self.feltWarmthMix = feltMuffle ? 0.14 : 0.06

        case .vibe:
            self.attackSec = 0.004
            self.releaseAt = max(0.85, duration * 1.40)
            self.releaseTau = 1.30
            let cut = 2200.0 + velocity * 4600.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.70, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.70, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .marimba:
            // Warm yarn-mallet rosewood marimba: clear wooden attack + round resonator warmth
            self.attackSec = 0.002
            self.releaseAt = max(0.65, duration * 1.35)
            self.releaseTau = 0.62
            let cut = 2400.0 + velocity * 3400.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            bodyL.reset(); bodyR.reset()
            bodyL.set(cutoffHz: 280.0, q: 1.0, sampleRate: sampleRate)
            bodyR.set(cutoffHz: 280.0, q: 1.0, sampleRate: sampleRate)
            self.feltWarmthMix = 0.08

        case .harp:
            self.attackSec = 0.005
            self.releaseAt = max(1.05, duration * 1.65)
            self.releaseTau = 1.50
            let cut = 2200.0 + velocity * 3000.0 // Silky Debussy concert harp (round pluck, zero metallic twang)
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .cello:
            self.attackSec = min(1.20, max(0.45, duration * 0.30))
            self.releaseAt = max(1.2, duration * 0.88)
            self.releaseTau = 1.40
            let cut = 2600.0 + velocity * 2400.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .violin:
            // Lush orchestral violin section swell: silky bow entry, warm air without scratch
            self.attackSec = min(1.35, max(0.50, duration * 0.34))
            self.releaseAt = max(1.3, duration * 0.90)
            self.releaseTau = 1.55
            let cut = 2800.0 + velocity * 2400.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .soloViolin:
            // Intimate chamber solo violin: expressive singing vibrato, sweet upper harmonic sheen
            self.attackSec = min(0.95, max(0.32, duration * 0.26))
            self.releaseAt = max(1.1, duration * 0.88)
            self.releaseTau = 1.45
            let cut = 2900.0 + velocity * 2600.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .flute:
            // Debussy solo flute (expvib): velvety breath entry, warm silky phrasing, zero piercing air
            self.attackSec = min(0.34, max(0.14, duration * 0.14))
            self.releaseAt = max(0.85, duration * 0.88)
            self.releaseTau = 0.95
            let cut = 2300.0 + velocity * 2100.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .clarinet:
            // Warm woody chamber clarinet (chalumeau & throat): liquid hollow warmth, tender breath
            self.attackSec = min(0.30, max(0.12, duration * 0.12))
            self.releaseAt = max(0.85, duration * 0.88)
            self.releaseTau = 0.90
            let cut = 1800.0 + velocity * 1700.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.70, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.70, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .trumpet:
            // Smoky Miles Davis Harmon-mute trumpet: smooth warm breath entry, velvety upper roll-off (zero harsh buzz)
            self.attackSec = min(0.34, max(0.14, duration * 0.16))
            self.releaseAt = max(0.90, duration * 0.90)
            self.releaseTau = 1.05
            let cut = 1450.0 + velocity * 1250.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.68, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0

        case .contrabass:
            // Real upright double-bass pizzicato: tight woody pluck, rich 160 Hz chamber body, clean mono anchor
            self.attackSec = 0.002
            self.releaseAt = max(0.18, duration * 1.05)
            self.releaseTau = 0.14
            let cut = 950.0 + velocity * 1450.0
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: cut, q: 0.72, sampleRate: sampleRate)
            lpR.set(cutoffHz: cut, q: 0.72, sampleRate: sampleRate)
            bodyL.reset(); bodyR.reset()
            bodyL.set(cutoffHz: 155.0, q: 1.05, sampleRate: sampleRate)
            bodyR.set(cutoffHz: 155.0, q: 1.05, sampleRate: sampleRate)
            self.feltWarmthMix = 0.10

        case .glass:
            self.attackSec = 0.38
            self.releaseAt = max(1.5, duration * 1.1)
            self.releaseTau = 1.6
            lpL.reset(); lpR.reset()
            lpL.set(cutoffHz: 6400.0, q: 0.70, sampleRate: sampleRate)
            lpR.set(cutoffHz: 6400.0, q: 0.70, sampleRate: sampleRate)
            self.feltWarmthMix = 0.0
        }

        self.level = Float(level)
        let angle = Float((pan + 1.0) * 0.25 * Double.pi)
        self.panL = cos(angle)
        self.panR = sin(angle)
        return true
    }

    /// Gently dampens a ringing monophonic voice (e.g. upright contrabass) when the next note strikes.
    @inline(__always)
    mutating func softRelease(tau: Double = 0.055) {
        guard active else { return }
        releaseAt = min(releaseAt, age)
        releaseTau = min(releaseTau, tau)
    }

    @inline(__always)
    mutating func step(dt: Double) -> (Float, Float) {
        guard active, let z = zone else { return (0, 0) }
        let idx = Int(readPos)
        if idx >= z.frameCount - 3 {
            active = false
            return (0, 0)
        }

        // 4-point Hermite cubic interpolation (zero pitch-shift zippering or graininess)
        let frac = Float(readPos - floor(readPos))
        let iM1 = max(0, idx - 1)
        let i1 = idx + 1
        let i2 = min(z.frameCount - 1, idx + 2)

        let rawL = AudioMath.hermite(z.sampleL(iM1), z.sampleL(idx), z.sampleL(i1), z.sampleL(i2), frac: frac)
        let rawR = AudioMath.hermite(z.sampleR(iM1), z.sampleR(idx), z.sampleR(i1), z.sampleR(i2), frac: frac)

        readPos += rate
        age += dt

        // Smooth S-curve attack & exponential damper tail
        var env: Float = 1.0
        if age < attackSec {
            env = Float(AudioMath.smoothstep(age / max(0.001, attackSec)))
        } else if age > releaseAt {
            env = Float(exp(-(age - releaseAt) / releaseTau))
            // -60 dB: inaudible under the room, and frees the voice sooner for busy worlds
            if env < 0.001 {
                active = false
                return (0, 0)
            }
        }

        // Preserve natural stereo mic image while nudging smoothly toward desired pan
        var fL = lpL.lowpass(rawL)
        var fR = lpR.lowpass(rawR)
        if feltWarmthMix > 0.001 {
            fL += bodyL.bandpass(fL) * feltWarmthMix
            fR += bodyR.bandpass(fR) * feltWarmthMix
        }

        let gain = env * level
        // Blend 55% natural stereo recording width + 45% panned center placement
        let mono = 0.5 * (fL + fR)
        let fold = mono * (0.55 - naturalWidth)
        let outL = (fL * naturalWidth + fold + mono * panL * 0.65) * gain
        let outR = (fR * naturalWidth + fold + mono * panR * 0.65) * gain
        return (outL, outR)
    }
}

// MARK: - Seamless Real-Time Crossfaded Studio Rain Field-Recording Player

/// Plays our CC0-1.0 real 48 kHz studio rain recording (`rain_bed.m4a`) with:
/// - 2400-sample AAC priming trim on both ends (zero encoder-padding clicks)
/// - Live 3.0-second equal-power cosine/sine crossfade loop (zero audible seam forever)
/// - Gentle slow-breathing Cytomic velvet lowpass (2.6 kHz .. 4.8 kHz) so rain sits cozily
///   behind the vibraphone, harp, and friction wine glasses like a Kyoto courtyard window.
struct StudioRainPlayer: @unchecked Sendable {
    private let bed: DecodedSampleZone?
    private let trimStart: Int
    private let loopLength: Int
    private let xfadeLength: Int
    private var cursor: Int = 0
    private var lpL = CytomicSVF(cutoffHz: 3600, q: 0.62)
    private var lpR = CytomicSVF(cutoffHz: 3600, q: 0.62)
    private var sampleCounter: Int = 0

    var isAvailable: Bool { bed != nil && loopLength > xfadeLength * 2 }

    init(bank: StudioSampleBank = .shared) {
        self.bed = bank.rainBed
        let total = bank.rainBed?.frameCount ?? 0
        let trim = 2400 // skip AAC encoder priming/padding cleanly
        let usable = max(0, total - trim * 2)
        let xfade = min(144_000, usable / 4) // 3.0s equal-power crossfade at 48 kHz
        self.trimStart = trim
        self.xfadeLength = max(4096, xfade)
        self.loopLength = max(0, usable - self.xfadeLength)
    }

    mutating func reset() {
        cursor = 0
        lpL.reset()
        lpR.reset()
    }

    @inline(__always)
    mutating func step(clockSec: Double, spaceBloom: Double, sampleRate: Double = 48_000.0) -> (Float, Float) {
        guard let z = bed, loopLength > xfadeLength else { return (0, 0) }

        if (sampleCounter & 127) == 0 {
            // Subtle organic weather breath (distant velvet rain opens and softens slowly)
            let breath = 0.5 + 0.5 * sin(clockSec * 0.11) * cos(clockSec * 0.047)
            let cutHz = 2500.0 + (0.6 * breath + 0.4 * spaceBloom) * 2300.0
            lpL.set(cutoffHz: cutHz, q: 0.62, sampleRate: sampleRate)
            lpR.set(cutoffHz: cutHz, q: 0.62, sampleRate: sampleRate)
        }
        sampleCounter &+= 1

        let idxA = trimStart + cursor
        var outL = z.sampleL(idxA)
        var outR = z.sampleR(idxA)

        // Seamless equal-power cosine/sine overlap at loop boundary
        if cursor < xfadeLength {
            let t = Double(cursor) / Double(xfadeLength)
            let gIn = Float(sin(0.5 * Double.pi * t))
            let gOut = Float(cos(0.5 * Double.pi * t))
            let idxB = trimStart + loopLength + cursor
            outL = outL * gIn + z.sampleL(idxB) * gOut
            outR = outR * gIn + z.sampleR(idxB) * gOut
        }

        cursor += 1
        if cursor >= loopLength { cursor = 0 }

        // Tucked softly (~ -29 dBFS in final mix) so real rain cradles the music without ever sounding noisy
        return (lpL.lowpass(outL) * 0.082, lpR.lowpass(outR) * 0.082)
    }
}

import AVFoundation
import Foundation
import Synchronization

public enum FocusSoundscape: String, CaseIterable, Identifiable, Sendable {
    case focus
    case pulse
    case rain
    case still
    case dive
    case drift
    case groove
    case velvet
    // Satie Lab only, until approved. Furniture Music composes new music in Satie's language;
    // the repertoire worlds below play the composers' own pieces and serve as Lab benchmarks.
    case lateLight
    case creek
    case mossGarden
    case soirDete
    case nightDrive
    case blackCircuit
    case loops
    case furniture
    case gymnopedies
    case gnossiennes
    case sarabandes
    case debussy
    case faure
    case scriabin

    public var id: String { rawValue }

    /// Worlds shown in the apps (6 iconic single-row channels — clean Swiss geometry everywhere).
    public static let shipping: [FocusSoundscape] = [.focus, .pulse, .groove, .rain, .dive, .drift]

    /// Ordered multi-movement suite played when this channel is active.
    public var suiteMovements: [FocusSoundscape] {
        switch self {
        case .focus:  return [.focus, .creek, .lateLight, .mossGarden, .soirDete, .loops]
        case .pulse:  return [.pulse, .nightDrive, .blackCircuit]
        case .groove: return [.groove, .velvet]
        case .rain:   return [.rain, .still]
        case .drift:  return [.drift, .debussy, .faure, .gnossiennes, .scriabin]
        default:      return [self]
        }
    }

    public var isSuite: Bool { suiteMovements.count > 1 }

    /// Musical albums automatically glide between movements (~2.5–3 min each); RAIN holds your chosen atmosphere
    /// (Rain & Glass or Still) steadily until you switch it manually.
    public var autoAdvancesSuite: Bool {
        switch self {
        case .focus, .pulse, .groove, .drift: return true
        default: return false
        }
    }

    /// Maps any movement or retired top-level channel cleanly back to its parent shipping channel.
    public var canonicalChannel: FocusSoundscape {
        if Self.shipping.contains(self) { return self }
        for channel in Self.shipping where channel.suiteMovements.contains(self) {
            return channel
        }
        return .focus
    }

    public var isLabOnly: Bool { !Self.shipping.contains(self) }

    /// Worlds played on the open piano with the concert-room sound (Furniture Music and the repertoire).
    public var isPianoWorld: Bool { self == .loops || self == .furniture || SatieRepertoire.collection(for: self) != nil }

    public var title: String {
        switch self {
        case .focus: return SatieL10n.string("soundscape.focus.title", fallback: "Soft Light")
        case .pulse: return SatieL10n.string("soundscape.pulse.title", fallback: "Kinetic Pulse")
        case .rain:  return SatieL10n.string("soundscape.rain.title", fallback: "Rain & Glass")
        case .still: return SatieL10n.string("soundscape.still.title", fallback: "Still")
        case .dive:  return SatieL10n.string("soundscape.dive.title", fallback: "Deep Dive")
        case .drift: return SatieL10n.string("soundscape.drift.title", fallback: "Gymnopédie")
        case .groove: return SatieL10n.string("soundscape.groove.title", fallback: "Low Sun")
        case .velvet: return "After Hours"
        case .lateLight: return "Late Light"
        case .creek: return "Creek"
        case .mossGarden: return "Moss Garden"
        case .soirDete: return "Soir d'Été"
        case .nightDrive: return "Night Drive"
        case .blackCircuit: return "Black Circuit"
        case .loops: return "Loops"
        case .furniture: return "Furniture Music (generated)"
        case .gymnopedies: return "Gymnopédies"
        case .gnossiennes: return "Gnossiennes"
        case .sarabandes: return "Sarabandes"
        case .debussy: return "Clair de Lune"
        case .faure: return "Pavane"
        case .scriabin: return "Préludes"
        }
    }

    public var shortLabel: String {
        switch self {
        case .focus: return SatieL10n.string("soundscape.focus.short", fallback: "FOCUS")
        case .pulse: return SatieL10n.string("soundscape.pulse.short", fallback: "PULSE")
        case .rain:  return SatieL10n.string("soundscape.rain.short", fallback: "RAIN")
        case .still: return SatieL10n.string("soundscape.still.short", fallback: "STILL")
        case .dive:  return SatieL10n.string("soundscape.dive.short", fallback: "DIVE")
        case .drift: return SatieL10n.string("soundscape.drift.short", fallback: "NIGHT")
        case .groove: return SatieL10n.string("soundscape.groove.short", fallback: "GROOVE")
        case .velvet: return "VELVET"
        case .lateLight: return "LATE"
        case .creek: return "CREEK"
        case .mossGarden: return "MOSS"
        case .soirDete: return "SOIR"
        case .nightDrive: return "DRIVE"
        case .blackCircuit: return "CIRCUIT"
        case .loops: return "LOOPS"
        case .furniture: return "SATIE"
        case .gymnopedies: return "GYMNO"
        case .gnossiennes: return "GNOSS"
        case .sarabandes: return "SARABANDE"
        case .debussy: return "DEBUSSY"
        case .faure: return "FAURÉ"
        case .scriabin: return "SCRIABIN"
        }
    }

    public var subtitle: String {
        switch self {
        case .focus: return SatieL10n.string("soundscape.focus.subtitle", fallback: "Deep Work · Felt Piano & Vibe")
        case .pulse: return SatieL10n.string("soundscape.pulse.subtitle", fallback: "Flow Momentum · Silky Analog")
        case .rain:  return SatieL10n.string("soundscape.rain.subtitle", fallback: "Kyoto Rain · Singing Glass")
        case .still: return SatieL10n.string("soundscape.still.subtitle", fallback: "Deep Reading · Zero Melody")
        case .dive:  return SatieL10n.string("soundscape.dive.subtitle", fallback: "Meditation · Breath & Bowls")
        case .drift: return SatieL10n.string("soundscape.drift.subtitle", fallback: "Late Night · Piano & Cello")
        case .groove: return SatieL10n.string("soundscape.groove.subtitle", fallback: "Steady Flow · Keys, Bass & Brushes")
        case .velvet: return "Slow Burn · Rhodes, Bass & Muted Horn"
        case .lateLight: return "Late Afternoon · Felt Piano & Vibe"
        case .creek: return "Sunlit Kankyō · Marimba, Vibe & Flute"
        case .mossGarden: return "Green Stillness · Glass Bells & Piano"
        case .soirDete: return "Impressionist · Piano, Harp & Winds"
        case .nightDrive: return "Melodic House · Piano, Sub & Pulse"
        case .blackCircuit: return "Dark 2-Step · Analog Bass & Keys"
        case .loops: return "Six piano phrases on unequal loops · never the same"
        case .furniture: return "New music in Satie's language · never the same"
        case .gymnopedies: return "Satie, 1888 · Nos. 1–3, endless"
        case .gnossiennes: return "Satie, 1890 · Nos. 1–3, endless"
        case .sarabandes: return "Satie, 1887 · Nos. 1–3, endless"
        case .debussy: return "Debussy · Clair de lune, Rêverie, Bruyères, Arabesque"
        case .faure: return "Fauré · Pavane, Après un rêve, Berceuse"
        case .scriabin: return "Scriabin · Préludes Op. 16 and Op. 11"
        }
    }
}

/// Live cognitive-load / modulation-depth control (real-time atomic modulation).
public enum SoundIntensity: String, CaseIterable, Identifiable, Sendable {
    case still
    case flow
    case deep

    public var id: String { rawValue }

    public var rawIndex: Int {
        switch self {
        case .still: return 0
        case .flow: return 1
        case .deep: return 2
        }
    }

    public var label: String {
        switch self {
        case .still: return SatieL10n.string("intensity.still", fallback: "STILL")
        case .flow: return SatieL10n.string("intensity.flow", fallback: "FLOW")
        case .deep: return SatieL10n.string("intensity.deep", fallback: "DEEP")
        }
    }
}

/// Optional independent acoustic speech-masking layer underneath any soundscape.
public enum MaskingBed: String, CaseIterable, Identifiable, Sendable {
    case off
    case rain
    case brown

    public var id: String { rawValue }

    public var rawIndex: Int {
        switch self {
        case .off: return 0
        case .rain: return 1
        case .brown: return 2
        }
    }

    public var label: String {
        switch self {
        case .off: return SatieL10n.string("masking.off", fallback: "None")
        case .rain: return SatieL10n.string("masking.rain", fallback: "Rain")
        case .brown: return SatieL10n.string("masking.brown", fallback: "Brown Noise")
        }
    }
}

/// Optional user override for circadian tone voicing (Auto follows local biological clock).
public enum CircadianOverride: String, CaseIterable, Identifiable, Sendable {
    case auto
    case crisp
    case warm

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: return SatieL10n.string("circadian.override.auto", fallback: "AUTO")
        case .crisp: return SatieL10n.string("circadian.override.crisp", fallback: "CRISP")
        case .warm: return SatieL10n.string("circadian.override.warm", fallback: "WARM")
        }
    }

    public func resolvedPhase(date: Date = Date()) -> CircadianPhase {
        switch self {
        case .auto: return CircadianPhase.current(date: date)
        case .crisp: return .morning
        case .warm: return .night
        }
    }
}

public enum CircadianPhase: Int, Sendable {
    case morning = 0    // 06:00 - 11:59 (luminous, open)
    case afternoon = 1  // 12:00 - 19:59 (balanced, grounded)
    case night = 2      // 20:00 - 05:59 (warmer transposition & softer air)

    public static func current(date: Date = Date()) -> CircadianPhase {
        let hour = Calendar.current.component(.hour, from: date)
        if hour >= 6 && hour < 12 { return .morning }
        if hour >= 12 && hour < 20 { return .afternoon }
        return .night
    }

    public var label: String {
        switch self {
        case .morning: return SatieL10n.string("circadian.phase.morning", fallback: "MORNING")
        case .afternoon: return SatieL10n.string("circadian.phase.afternoon", fallback: "DAY")
        case .night: return SatieL10n.string("circadian.phase.night", fallback: "NIGHT")
        }
    }

    public var detailedLabel: String {
        switch self {
        case .morning: return SatieL10n.string("circadian.detail.morning", fallback: "MORNING RISE")
        case .afternoon: return SatieL10n.string("circadian.detail.afternoon", fallback: "DAY FLOW")
        case .night: return SatieL10n.string("circadian.detail.night", fallback: "NOCTURNAL · WARM")
        }
    }

    /// Normalized biological alertness curve ∈ [0, 1] across a 24-hour day (for hairline circadian graph).
    public static func energyCurve(hour: Double) -> Double {
        // Classic two-peak human circadian alertness wave: rise 7-11am, gentle dip 2-3pm, evening wind-down 9pm+
        let h = ((hour.truncatingRemainder(dividingBy: 24.0)) + 24.0).truncatingRemainder(dividingBy: 24.0)
        let morningPeak = exp(-pow((h - 10.5) / 3.8, 2.0)) * 0.92
        let lateAfternoon = exp(-pow((h - 17.5) / 3.2, 2.0)) * 0.76
        let baseline = 0.14
        return max(0.08, min(1.0, baseline + max(morningPeak, lateAfternoon)))
    }
}

public struct VisualNoteEvent: Sendable {
    public let pitchNorm: Float  // 0.0 (MIDI 36) .. 1.0 (MIDI 96)
    public let pan: Float        // -1.0 (left) .. +1.0 (right)
    public let velocity: Float   // 0.0 .. 1.0
    public let age: Float        // seconds since note struck (>= 99.0 when inactive)
    public let kind: Float       // 0 = figure/arp, 1 = melody, 2 = glint, 3 = sustain/chord

    public static let inactive = VisualNoteEvent(pitchNorm: 0.5, pan: 0, velocity: 0, age: 99.0, kind: 0)
}

public struct VisualMusicalFrame: Sendable {
    public let notes: [VisualNoteEvent]  // Always 12 slots
    public let chordAge: Float           // Seconds since last chord change (>= 99.0 when inactive)
    public let barPhase: Float           // 0..1 within current bar
    public let isPlaying: Bool
    public let breathPhase: Float        // 0..1 live resonance breath pacer (Deep Dive)
    public let meditationDepth: Float    // 0..1 physiological descent arc (Arrival -> Depth)
    public let binauralDeltaHz: Float    // Live binaural beat frequency (Hz)
    public let isDeepDive: Bool

    public static let empty = VisualMusicalFrame(
        notes: [VisualNoteEvent](repeating: .inactive, count: 12),
        chordAge: 99.0,
        barPhase: 0,
        isPlaying: false,
        breathPhase: 0.5,
        meditationDepth: 0.0,
        binauralDeltaHz: 0.0,
        isDeepDive: false
    )
}

/// Lock-free 12-slot atomic musical event ring connecting the real-time Core Audio thread directly to Metal.
/// Each slot packs (pitchU8 | panU8 | velU8 | kindU4 | stampMsU36) into a single Atomic<UInt64>.
final class VisualNoteRing: @unchecked Sendable {
    private let s0  = Atomic<UInt64>(0)
    private let s1  = Atomic<UInt64>(0)
    private let s2  = Atomic<UInt64>(0)
    private let s3  = Atomic<UInt64>(0)
    private let s4  = Atomic<UInt64>(0)
    private let s5  = Atomic<UInt64>(0)
    private let s6  = Atomic<UInt64>(0)
    private let s7  = Atomic<UInt64>(0)
    private let s8  = Atomic<UInt64>(0)
    private let s9  = Atomic<UInt64>(0)
    private let s10 = Atomic<UInt64>(0)
    private let s11 = Atomic<UInt64>(0)

    let clockMsAtom = Atomic<UInt64>(0)
    let chordStampMsAtom = Atomic<UInt64>(0)
    let meditationStateAtom = Atomic<UInt64>(0)
    private var writeCursor: Int = 0

    @inline(__always)
    private func storeSlot(_ idx: Int, _ val: UInt64) {
        switch idx {
        case 0:  s0.store(val, ordering: .releasing)
        case 1:  s1.store(val, ordering: .releasing)
        case 2:  s2.store(val, ordering: .releasing)
        case 3:  s3.store(val, ordering: .releasing)
        case 4:  s4.store(val, ordering: .releasing)
        case 5:  s5.store(val, ordering: .releasing)
        case 6:  s6.store(val, ordering: .releasing)
        case 7:  s7.store(val, ordering: .releasing)
        case 8:  s8.store(val, ordering: .releasing)
        case 9:  s9.store(val, ordering: .releasing)
        case 10: s10.store(val, ordering: .releasing)
        default: s11.store(val, ordering: .releasing)
        }
    }

    @inline(__always)
    private func loadSlot(_ idx: Int) -> UInt64 {
        switch idx {
        case 0:  return s0.load(ordering: .acquiring)
        case 1:  return s1.load(ordering: .acquiring)
        case 2:  return s2.load(ordering: .acquiring)
        case 3:  return s3.load(ordering: .acquiring)
        case 4:  return s4.load(ordering: .acquiring)
        case 5:  return s5.load(ordering: .acquiring)
        case 6:  return s6.load(ordering: .acquiring)
        case 7:  return s7.load(ordering: .acquiring)
        case 8:  return s8.load(ordering: .acquiring)
        case 9:  return s9.load(ordering: .acquiring)
        case 10: return s10.load(ordering: .acquiring)
        default: return s11.load(ordering: .acquiring)
        }
    }

    func clear() {
        for i in 0..<12 { storeSlot(i, 0) }
        clockMsAtom.store(0, ordering: .releasing)
        chordStampMsAtom.store(0, ordering: .releasing)
        meditationStateAtom.store(0, ordering: .releasing)
        writeCursor = 0
    }

    @inline(__always)
    func recordNote(midi: Int, pan: Double, velocity: Double, kind: Int, clockSec: Double) {
        let stampMs = UInt64(max(1.0, clockSec * 1000.0 + 1.0)) & 0x0F_FFFF_FFFF // 36 bits, non-zero
        let pitchN = max(0.0, min(1.0, Double(midi - 36) / 60.0))
        let panN = max(0.0, min(1.0, (pan + 1.0) * 0.5))
        let velN = max(0.05, min(1.0, velocity))
        let pU = UInt64(pitchN * 255.0) & 0xFF
        let aU = UInt64(panN * 255.0) & 0xFF
        let vU = UInt64(velN * 255.0) & 0xFF
        let kU = UInt64(kind & 0xF)
        let packed = stampMs | (pU << 36) | (aU << 44) | (vU << 52) | (kU << 60)
        storeSlot(writeCursor, packed)
        writeCursor = (writeCursor + 1) % 12
    }

    @inline(__always)
    func recordChordChange(clockSec: Double) {
        let stampMs = UInt64(max(1.0, clockSec * 1000.0 + 1.0))
        chordStampMsAtom.store(stampMs, ordering: .releasing)
    }

    @inline(__always)
    func updateClock(clockSec: Double) {
        let ms = UInt64(max(1.0, clockSec * 1000.0 + 1.0))
        clockMsAtom.store(ms, ordering: .releasing)
    }

    @inline(__always)
    func updateMeditation(breath01: Float, depth01: Float, deltaHz: Float, isDeepDive: Bool) {
        let bU = UInt64(max(0.0, min(1.0, breath01)) * 65535.0) & 0xFFFF
        let dU = UInt64(max(0.0, min(1.0, depth01)) * 65535.0) & 0xFFFF
        let fU = UInt64(max(0.0, min(20.0, deltaHz)) / 20.0 * 65535.0) & 0xFFFF
        let flag: UInt64 = isDeepDive ? 1 : 0
        let packed = bU | (dU << 16) | (fU << 32) | (flag << 48)
        meditationStateAtom.store(packed, ordering: .releasing)
    }

    func snapshot(isPlaying: Bool, barPhase: Float) -> VisualMusicalFrame {
        let nowMs = clockMsAtom.load(ordering: .acquiring)
        guard isPlaying, nowMs > 0 else { return .empty }
        var out: [VisualNoteEvent] = []
        out.reserveCapacity(12)
        for i in 0..<12 {
            let packed = loadSlot(i)
            let stampMs = packed & 0x0F_FFFF_FFFF
            if stampMs == 0 || nowMs < stampMs {
                out.append(.inactive)
                continue
            }
            let age = Float(nowMs - stampMs) * 0.001
            if age > 15.0 {
                out.append(.inactive)
                continue
            }
            let pitchNorm = Float((packed >> 36) & 0xFF) / 255.0
            let pan = (Float((packed >> 44) & 0xFF) / 255.0) * 2.0 - 1.0
            let velocity = Float((packed >> 52) & 0xFF) / 255.0
            let kind = Float((packed >> 60) & 0xF)
            out.append(VisualNoteEvent(pitchNorm: pitchNorm, pan: pan, velocity: velocity, age: age, kind: kind))
        }
        let chordStamp = chordStampMsAtom.load(ordering: .acquiring)
        let chordAge: Float = (chordStamp > 0 && nowMs >= chordStamp) ? Float(nowMs - chordStamp) * 0.001 : 99.0
        let medPacked = meditationStateAtom.load(ordering: .acquiring)
        let isDeep = ((medPacked >> 48) & 1) != 0
        let breathPhase = isDeep ? (Float(medPacked & 0xFFFF) / 65535.0) : 0.5
        let medDepth = isDeep ? (Float((medPacked >> 16) & 0xFFFF) / 65535.0) : 0.0
        let deltaHz = isDeep ? (Float((medPacked >> 32) & 0xFFFF) / 65535.0 * 20.0) : 0.0
        return VisualMusicalFrame(
            notes: out,
            chordAge: chordAge,
            barPhase: barPhase,
            isPlaying: true,
            breathPhase: breathPhase,
            meditationDepth: medDepth,
            binauralDeltaHz: deltaHz,
            isDeepDive: isDeep
        )
    }
}

public struct ScoreTelemetry: Equatable, Sendable {
    public let barInForm: Int       // 0 ..< 32
    public let pass: Int            // 0 = Pass 1, 1 = Pass 2, ...
    public let chordIndex: Int
    public let didSwapFigure: Bool
    public let barProgress: Float   // 0 .. 1 within current bar

    public static let empty = ScoreTelemetry(barInForm: 0, pass: 0, chordIndex: 0, didSwapFigure: false, barProgress: 0)

    public static let chordLabels: [String] = [
        "A MAJ", "F# MIN", "D MAJ", "E SUS", "E MAJ", "B MIN", "C# MIN", "E 6", "A 6",
        "D MIN9", "F MAJ7", "C ADD9", "G 6", "A MIN7",
        "G MAJ7", "D MAJ7", "E MIN9", "A 9SUS",
        "D SUS2", "B MIN11", "G ADD9", "A SUS4", "E MIN11", "F MAJ7#11",
        "G 6/9", "F MAJ9", "C 6/9", "A MIN11", "E MIN7"
    ]

    public var chordLabel: String {
        guard chordIndex >= 0 && chordIndex < Self.chordLabels.count else { return "A MAJ" }
        return Self.chordLabels[chordIndex]
    }

    public static func chordIndex(for name: String) -> Int {
        switch name {
        case "A":     return 0
        case "F#m":   return 1
        case "D":     return 2
        case "Esus":  return 3
        case "E":     return 4
        case "Bm":    return 5
        case "C#m":   return 6
        case "E6":    return 7
        case "A6":    return 8
        case "Dm9":   return 9
        case "Fmaj7": return 10
        case "Cadd9": return 11
        case "G6":    return 12
        case "Am7":   return 13
        case "Gmaj7": return 14
        case "Dmaj7": return 15
        case "Em9":   return 16
        case "A9sus": return 17
        case "Dsus2": return 18
        case "Bm11":  return 19
        case "Gadd9": return 20
        case "Asus4": return 21
        case "Em11":  return 22
        case "Fmaj7#11": return 23
        case "G6/9":  return 24
        case "Fmaj9": return 25
        case "C6/9":  return 26
        case "Am11":  return 27
        case "Em7":   return 28
        default:      return 0
        }
    }
}

// MARK: - Lock-Free SPSC Pre-Composed Bar Ring Buffer (Zero Heap Allocations on Core Audio Thread)

/// Pre-allocated fixed-capacity bar event slot stored inline so the audio render thread
/// reads upcoming bars with zero Swift Array/Set allocations, zero locks, and zero sorting.
struct PrecomposedBarSlot: Sendable {
    static let maxBells = 72 // Low Sun bars carry drums, bass and comping
    static let maxSustained = 16

    var barIndex: Int = 0
    var barInForm: Int = 0
    var pass: Int = 0
    var chordIndex: Int = 0
    var rootMidi: Int = 45
    var didSwapFigure: Bool = false
    var secondsPerBeat: Double = 0.8333
    var secondsPerBar: Double = 3.3333
    var macroFilterHorizon: Double = 0.75
    var macroSpaceBloom: Double = 0.55
    var macroResonance: Double = 0.45
    var repertoirePiece: Int = -1
    var movementModeIdx: Int = 0

    var bellCount: Int = 0
    var bells: [ScoredBellEvent]
    var sustainCount: Int = 0
    var sustained: [ScoredSustainEvent]

    init() {
        let emptyBell = ScoredBellEvent(kind: .figure, at: 0, midi: 60, duration: 0.5, velocity: 0.5, level: 0, pan: 0)
        let emptySus = ScoredSustainEvent(kind: .pad, at: 0, midi: 60, duration: 2.0, level: 0, pan: 0)
        self.bells = [ScoredBellEvent](repeating: emptyBell, count: Self.maxBells)
        self.sustained = [ScoredSustainEvent](repeating: emptySus, count: Self.maxSustained)
    }

    mutating func populate(from composed: ComposedBar, movementModeIdx: Int = 0) {
        barIndex = composed.barIndex
        barInForm = composed.barInForm
        pass = composed.pass
        chordIndex = ScoreTelemetry.chordIndex(for: composed.chordName)
        rootMidi = composed.rootMidi
        didSwapFigure = composed.didSwapFigure
        secondsPerBeat = composed.secondsPerBeat
        secondsPerBar = composed.secondsPerBar
        macroFilterHorizon = composed.macroFilterHorizon
        macroSpaceBloom = composed.macroSpaceBloom
        macroResonance = composed.macroResonance
        repertoirePiece = composed.corpusIndex >= 1000 ? composed.corpusIndex / 1000 - 1 : -1
        self.movementModeIdx = movementModeIdx

        let sortedBells = composed.bells.sorted { $0.at < $1.at }
        bellCount = min(Self.maxBells, sortedBells.count)
        for i in 0..<bellCount { bells[i] = sortedBells[i] }

        let sortedSus = composed.sustained.sorted { $0.at < $1.at }
        sustainCount = min(Self.maxSustained, sortedSus.count)
        for i in 0..<sustainCount { sustained[i] = sortedSus[i] }
    }
}

/// Lock-free Single-Producer / Single-Consumer ring of 16 pre-composed bars (~35–65 seconds of lookahead).
/// Producer runs on a utility background queue; audio thread only loads/stores acquire/release atomics.
final class LockFreeBarQueue: @unchecked Sendable {
    private static let capacity = 16
    private static let mask = 15

    private let writeIdx = Atomic<Int>(0)
    private let readIdx = Atomic<Int>(0)
    private var slots: [PrecomposedBarSlot]

    init() {
        self.slots = (0..<Self.capacity).map { _ in PrecomposedBarSlot() }
    }

    var availableCount: Int {
        let w = writeIdx.load(ordering: .acquiring)
        let r = readIdx.load(ordering: .acquiring)
        return max(0, w - r)
    }

    /// Producer-only: clears queue by advancing read index to write index before refilling.
    func clearProducerSide() {
        let w = writeIdx.load(ordering: .acquiring)
        readIdx.store(w, ordering: .releasing)
    }

    /// Producer-only: writes next composed bar into ring if space remains.
    @discardableResult
    func enqueue(_ bar: ComposedBar, movementModeIdx: Int = 0) -> Bool {
        let w = writeIdx.load(ordering: .relaxed)
        let r = readIdx.load(ordering: .acquiring)
        guard (w - r) < Self.capacity - 1 else { return false }
        slots[w & Self.mask].populate(from: bar, movementModeIdx: movementModeIdx)
        writeIdx.store(w + 1, ordering: .releasing)
        return true
    }

    /// Audio-thread-only (zero allocations, zero locks): copies next pre-composed bar into `dest`.
    func dequeue(into dest: inout PrecomposedBarSlot) -> Bool {
        let r = readIdx.load(ordering: .relaxed)
        let w = writeIdx.load(ordering: .acquiring)
        guard r < w else { return false }
        let src = slots[r & Self.mask]
        dest.barIndex = src.barIndex
        dest.barInForm = src.barInForm
        dest.pass = src.pass
        dest.chordIndex = src.chordIndex
        dest.rootMidi = src.rootMidi
        dest.didSwapFigure = src.didSwapFigure
        dest.secondsPerBeat = src.secondsPerBeat
        dest.secondsPerBar = src.secondsPerBar
        dest.macroFilterHorizon = src.macroFilterHorizon
        dest.macroSpaceBloom = src.macroSpaceBloom
        dest.macroResonance = src.macroResonance
        dest.repertoirePiece = src.repertoirePiece
        dest.movementModeIdx = src.movementModeIdx
        dest.bellCount = src.bellCount
        for i in 0..<src.bellCount { dest.bells[i] = src.bells[i] }
        dest.sustainCount = src.sustainCount
        for i in 0..<src.sustainCount { dest.sustained[i] = src.sustained[i] }
        readIdx.store(r + 1, ordering: .releasing)
        return true
    }
}

// MARK: - FocusSoundEngine (Satie Audio Engine v3)

/// Studio-grade procedural furniture-music synthesizer (`AVAudioEngine` + zero-allocation `AVAudioSourceNode`).
/// Satie Audio Engine v3:
/// - 4 distinct physical instruments: Vactrol Glassy Bell (Soft Light), Karplus-Strong Felt Piano (Gymnopédie),
///   PolyBLEP ZDF Analog + 3:4 Buchla Plucks + Sidechain Sub-Groove (Kinetic Pulse),
///   3-Layer Minnaert Physical Rain + Chladni Singing Bowls (Rain & Glass)
/// - Roland RE-201-inspired wow/flutter saturating Tape Space Echo + Dual-LFO Stereo Chorus
/// - Studio Acoustic Space: Pre-delay + 8-tap Early Reflections + 4-stage Allpass Diffuser + 8x8 Modulated FDN
/// - Audiophile Master Bus: <130 Hz strict mono sub-bass, M/S upper-air bloom, even-order transformer warmth,
///   35 ms RMS optical glue compressor, and 2.5 ms lookahead true-peak limiter
/// - Eno prime-length (5, 7, 11, 13 bar) macro evolution + lock-free off-thread bar pre-composer
public final class FocusSoundEngine: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let ringBuffer: StereoRingBuffer

    private let renderState = FocusRenderState()
    private let lifecycleLock = NSLock()
    private var isEngineRunning = false
    private var mixWithOthersEnabled = false
    private var engineObservers: [NSObjectProtocol] = []

    // Background utility producer that keeps LockFreeBarQueue topped up off the Core Audio thread
    private let producerQueue = DispatchQueue(label: "com.strangechances.satie.score-producer", qos: .utility)
    private var producerTimer: DispatchSourceTimer?
    private var producerRNG = SeededRNG(seed: 42)
    private var producerOracle = ScoreOracleNavigator()
    private var producerSeed: UInt32 = 42
    private var producerNextBarIndex: Int = 0
    private var producerMode: FocusSoundscape = .focus
    private var producerMovementIdx: Int = 0
    private var producerBarsInMovement: Int = 0
    private var producerPendingBridge: (FocusSoundscape, FocusSoundscape)? = nil
    /// Pitch classes of the last bar handed to the queue, so a bridge can pick a note both movements share
    private var producerLastPitchClasses: Set<Int> = []
    /// Where each movement left off (next bar and score state), so returning to it continues rather than replaying
    /// its opening. Lives on the producer queue only.
    private var producerMovementResume: [FocusSoundscape: (bar: Int, oracle: ScoreOracleNavigator)] = [:]

    /// Remembers where `leaving` stopped and positions the producer at `entering`'s saved place (or its start).
    private func switchMovementLocked(from leaving: FocusSoundscape, to entering: FocusSoundscape) {
        StudioSampleBank.shared.prepare(for: entering)
        producerMovementResume[leaving] = (producerNextBarIndex, producerOracle)
        if let saved = producerMovementResume[entering] {
            // Resume on a 32-bar boundary so the movement re-enters at the top of its form
            producerNextBarIndex = (saved.bar / SatieScore.barsPerForm) * SatieScore.barsPerForm
            producerOracle = saved.oracle
            if producerNextBarIndex == 0 { producerOracle.reset(mode: entering) }
        } else {
            producerNextBarIndex = 0
            producerOracle.reset(mode: entering)
        }
    }
    private var producerCircadian: CircadianPhase = .afternoon
    private var producerIntensity: SoundIntensity = .flow

    /// Suite movement length: about 5½ minutes, snapped to whole 32-bar forms so every movement finishes its
    /// settling cadence before the bridge. Long enough for a movement to reach its varied later passes.
    private static func suiteBarsPerMovement(for movement: FocusSoundscape) -> Int {
        let passSec = Double(SatieScore.barsPerForm) * SatieScore.secondsPerBar(for: movement)
        let targetSec = 330.0
        let passes = max(1, Int(round(targetSec / max(30.0, passSec))))
        return passes * SatieScore.barsPerForm
    }

    public var isPlaying: Bool {
        renderState.isActiveAtom.load(ordering: .acquiring) != 0
    }

    public static var loadedAcousticSampleCount: Int {
        StudioSampleBank.shared.loadedZoneCount
    }

    /// Decodes every instrument up front (tests, benchmarks, Satie Lab); playback decodes only what each world uses.
    public static func prepareAllAcousticSamples() {
        StudioSampleBank.shared.prepareAll()
    }

    public var isDucked: Bool {
        renderState.isDuckedAtom.load(ordering: .acquiring) != 0
    }

    public var currentMode: FocusSoundscape {
        let raw = renderState.modeAtom.load(ordering: .acquiring)
        return FocusSoundscape.allCases[max(0, min(FocusSoundscape.allCases.count - 1, raw))]
    }

    /// The live movement currently sounding (e.g. Soft Light -> Late Light -> Soir d'Été -> Loops inside FOCUS).
    public var currentMovement: FocusSoundscape {
        let raw = renderState.movementModeAtom.load(ordering: .acquiring)
        if raw >= 0 && raw < FocusSoundscape.allCases.count {
            return FocusSoundscape.allCases[raw]
        }
        return currentMode
    }

    public var volume: Float {
        Float(bitPattern: renderState.volumeBitsAtom.load(ordering: .acquiring))
    }

    public var scoreTelemetry: ScoreTelemetry {
        let packed = renderState.telemetryPackedAtom.load(ordering: .acquiring)
        let bar = Int(packed & 0x3F)
        let pass = Int((packed >> 6) & 0x3FF)
        let chordIdx = Int((packed >> 16) & 0x3F)
        let swapped = ((packed >> 22) & 1) != 0
        let progQ = Float((packed >> 24) & 0xFF) / 255.0
        return ScoreTelemetry(barInForm: bar, pass: pass, chordIndex: chordIdx, didSwapFigure: swapped, barProgress: progQ)
    }

    /// In a repertoire world, the title of the piece now playing (e.g. "Clair de lune"); empty otherwise.
    public var currentPieceTitle: String {
        SatieRepertoire.pieceTitle(at: renderState.repertoirePieceAtom.load(ordering: .relaxed))
    }

    public func snapshotVisualMusicalFrame() -> VisualMusicalFrame {
        renderState.visualRing.snapshot(isPlaying: isPlaying, barPhase: scoreTelemetry.barProgress)
    }

    public init(ringBuffer: StereoRingBuffer) {
        self.ringBuffer = ringBuffer
        let phase = CircadianPhase.current()
        self.producerCircadian = phase
        renderState.circadianAtom.store(phase.rawValue, ordering: .releasing)
        // Warm CC0 studio sample bank off the audio thread so first Play has zero latency
        producerQueue.async {
            _ = StudioSampleBank.shared.loadedZoneCount
        }
        installPlatformEngineObservers()
    }

    deinit {
        for obs in engineObservers {
            NotificationCenter.default.removeObserver(obs)
        }
        engineObservers.removeAll()
        stopImmediately()
    }

    public func setMixWithOthers(_ enabled: Bool) {
        lifecycleLock.lock()
        let changed = (mixWithOthersEnabled != enabled)
        mixWithOthersEnabled = enabled
        let running = isEngineRunning
        #if os(iOS) || os(tvOS) || os(visionOS)
        if changed && running {
            try? configureAndActivateSessionLocked()
        }
        #endif
        lifecycleLock.unlock()
    }

    private func installPlatformEngineObservers() {
        #if os(iOS) || os(tvOS) || os(visionOS)
        let nc = NotificationCenter.default
        let cfgObs = nc.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: nil
        ) { [weak self] _ in
            self?.handleConfigurationChange(fullReset: false)
        }
        let resetObs = nc.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: AVAudioSession.sharedInstance(),
            queue: nil
        ) { [weak self] _ in
            self?.handleConfigurationChange(fullReset: true)
        }
        engineObservers = [cfgObs, resetObs]
        #endif
    }

    #if os(iOS) || os(tvOS) || os(visionOS)
    private func handleConfigurationChange(fullReset: Bool) {
        lifecycleLock.lock()
        let shouldBePlaying = (renderState.isActiveAtom.load(ordering: .acquiring) != 0)
        if fullReset {
            if let node = sourceNode {
                engine.detach(node)
                sourceNode = nil
            }
            engine.reset()
            isEngineRunning = false
        }
        lifecycleLock.unlock()

        guard shouldBePlaying else { return }
        Log.audio.info("iOS audio configuration changed (fullReset=\(fullReset, privacy: .public)); recovering playback")
        _ = start(mode: currentMode)
    }

    private func configureAndActivateSessionLocked() throws {
        let session = AVAudioSession.sharedInstance()
        let opts: AVAudioSession.CategoryOptions = mixWithOthersEnabled ? [.mixWithOthers] : []
        try session.setCategory(.playback, mode: .default, options: opts)
        try? session.setPreferredSampleRate(48_000)
        try? session.setPreferredIOBufferDuration(512.0 / 48_000.0)
        try session.setActive(true)
    }

    private func deactivateSessionIfIdleLocked() {
        guard !isEngineRunning else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    #endif

    /// Re-anchors the audio graph cleanly after macOS system wake so Core Audio never glitches or piles up bars.
    public func handleSystemWake() {
        guard isPlaying else { return }
        // Keep the current movement and carry on from the next bar
        refillScoreQueueFromStart(mode: currentMode, circadian: .current(), startBar: nil)
        renderState.wakeResetAtom.store(1, ordering: .releasing)
        lifecycleLock.lock()
        let needsRestart = isEngineRunning && !engine.isRunning
        lifecycleLock.unlock()
        if needsRestart {
            start(mode: currentMode)
        }
    }

    public func setVolume(_ value: Float) {
        let clamped = max(0.0, min(1.0, value))
        renderState.volumeBitsAtom.store(clamped.bitPattern, ordering: .releasing)
    }

    public func setMode(_ mode: FocusSoundscape) {
        let previous = currentMode
        if let idx = FocusSoundscape.allCases.firstIndex(of: mode) {
            renderState.modeAtom.store(idx, ordering: .releasing)
        }
        if previous != mode {
            refillScoreQueueFromStart(mode: mode, circadian: CircadianPhase(rawValue: renderState.circadianAtom.load(ordering: .acquiring)) ?? .afternoon)
            renderState.scoreResetAtom.store(1, ordering: .releasing)
        }
    }

    public func setCircadianPhase(_ phase: CircadianPhase) {
        let prev = renderState.circadianAtom.load(ordering: .acquiring)
        renderState.circadianAtom.store(phase.rawValue, ordering: .releasing)
        if prev != phase.rawValue {
            // A new time of day re-voices what's playing; it never restarts the suite or the movement
            refillScoreQueueFromStart(mode: currentMode, circadian: phase, startBar: nil)
            renderState.scoreResetAtom.store(1, ordering: .releasing)
        }
    }

    public func setDucked(_ ducked: Bool) {
        renderState.isDuckedAtom.store(ducked ? 1 : 0, ordering: .releasing)
    }

    public func setIntensity(_ intensity: SoundIntensity) {
        let prev = renderState.intensityAtom.load(ordering: .acquiring)
        renderState.intensityAtom.store(intensity.rawIndex, ordering: .releasing)
        if prev != intensity.rawIndex {
            let phase = CircadianPhase(rawValue: renderState.circadianAtom.load(ordering: .acquiring)) ?? .afternoon
            refillScoreQueueFromStart(mode: currentMode, circadian: phase, intensity: intensity, seed: producerSeed, startBar: nil)
        }
    }

    public func setMaskingBed(_ bed: MaskingBed) {
        renderState.maskingBedAtom.store(bed.rawIndex, ordering: .releasing)
    }

    /// Pass `nil` for infinite sessions, or normalized progress ∈ [0, 1] for timed session-arc audio choreography.
    public func setSessionProgress(_ progress: Float?) {
        let val: Float = progress.map { max(0.0, min(1.0, $0)) } ?? -1.0
        renderState.sessionProgressBitsAtom.store(val.bitPattern, ordering: .releasing)
    }

    /// Pass `nil` to return to Deep Dive's automatic 8.5 -> 5.5 bpm descent, or a closed-loop HRV target
    /// respiratory frequency (4.5..8.5 bpm) streamed from Apple Watch HealthKit biofeedback.
    public func setBiofeedbackBreathBPM(_ bpm: Double?) {
        let val: Float = bpm.map { Float(max(4.5, min(8.5, $0))) } ?? 0.0
        renderState.biofeedbackBreathBitsAtom.store(val.bitPattern, ordering: .releasing)
    }

    /// Smoothly shifts to the next movement (for Suites like FOCUS/NIGHT) or a fresh deterministic phrase.
    public func reseedPhrase() {
        if currentMode.isSuite {
            advanceMovement()
            return
        }
        let newSeed = UInt32.random(in: 100...999_999)
        let phase = CircadianPhase(rawValue: renderState.circadianAtom.load(ordering: .acquiring)) ?? .afternoon
        let intensity = SoundIntensity.allCases[max(0, min(SoundIntensity.allCases.count - 1, renderState.intensityAtom.load(ordering: .acquiring)))]
        // Jump into Pass 2+ on a fresh section boundary so the room refreshes organically immediately
        let freshStartBar = 32 + Int.random(in: 0..<4) * 8
        refillScoreQueueFromStart(mode: currentMode, circadian: phase, intensity: intensity, seed: newSeed, startBar: freshStartBar)
        renderState.softReseedAtom.store(1, ordering: .releasing)
    }

    /// Smoothly transitions a multi-movement suite (e.g. FOCUS: Soft Light -> Late Light -> Soir d'Été -> Loops)
    /// across a 1-bar common-tone "Ma" concert-hall breath into its next movement.
    public func advanceMovement() {
        let mode = currentMode
        let movements = mode.suiteMovements
        guard movements.count > 1 else {
            reseedPhrase()
            return
        }
        let nextIdx = producerQueue.sync { (producerMovementIdx + 1) % movements.count }
        selectMovement(movements[nextIdx])
    }

    /// The previous movement of a suite (media Previous), wrapping around.
    public func retreatMovement() {
        let movements = currentMode.suiteMovements
        guard movements.count > 1 else { return }
        let prevIdx = producerQueue.sync { (producerMovementIdx + movements.count - 1) % movements.count }
        selectMovement(movements[prevIdx])
    }

    /// Smoothly transitions a multi-movement channel directly to `target` across a 1-bar common-tone "Ma" breath.
    public func selectMovement(_ target: FocusSoundscape) {
        let mode = currentMode
        let movements = mode.suiteMovements
        guard let targetIdx = movements.firstIndex(of: target) else { return }
        let phase = CircadianPhase(rawValue: renderState.circadianAtom.load(ordering: .acquiring)) ?? .afternoon
        producerQueue.sync {
            let outgoing = movements[producerMovementIdx % movements.count]
            producerMovementIdx = targetIdx
            let incoming = movements[targetIdx]
            producerBarsInMovement = 0
            producerPendingBridge = nil
            if outgoing != incoming { switchMovementLocked(from: outgoing, to: incoming) }
            producerRNG = SeededRNG(seed: producerSeed &+ UInt32(targetIdx * 97))
            renderState.barQueue.clearProducerSide()

            let inIdx = FocusSoundscape.allCases.firstIndex(of: incoming) ?? 0
            renderState.movementModeAtom.store(inIdx, ordering: .releasing)
            if outgoing != incoming {
                let bridge = makeBridgeLocked(from: outgoing, to: incoming, circadian: phase)
                _ = renderState.barQueue.enqueue(bridge, movementModeIdx: inIdx)
            }
            for _ in 0..<9 {
                let composed = SatieScore.composeBar(
                    mode: incoming,
                    barIndex: producerNextBarIndex,
                    circadian: phase,
                    intensity: producerIntensity,
                    rng: &producerRNG,
                    navigator: &producerOracle
                )
                if renderState.barQueue.enqueue(composed, movementModeIdx: inIdx) {
                    producerNextBarIndex += 1
                    producerBarsInMovement += 1
                    producerLastPitchClasses = composed.allowedPitchClasses
                }
            }
        }
        renderState.softReseedAtom.store(1, ordering: .releasing)
    }

    /// Continue from absolute bar `bar` with the same seed (Satie Lab uses this to jump to a section).
    public func jumpToBar(_ bar: Int) {
        let phase = CircadianPhase(rawValue: renderState.circadianAtom.load(ordering: .acquiring)) ?? .afternoon
        refillScoreQueueFromStart(mode: currentMode, circadian: phase, seed: producerSeed, startBar: max(0, bar))
        renderState.softReseedAtom.store(1, ordering: .releasing)
    }

    public func triggerSessionChime() {
        renderState.chimeTriggerAtom.store(1, ordering: .releasing)
    }

    private func producerEnqueueNextLocked() -> Bool {
        let movements = producerMode.suiteMovements
        let activeMovement = movements[producerMovementIdx % movements.count]
        let activeIdx = FocusSoundscape.allCases.firstIndex(of: activeMovement) ?? 0

        if let (outM, inM) = producerPendingBridge {
            let bridge = makeBridgeLocked(from: outM, to: inM, circadian: producerCircadian)
            let inIdx = FocusSoundscape.allCases.firstIndex(of: inM) ?? 0
            if renderState.barQueue.enqueue(bridge, movementModeIdx: inIdx) {
                producerPendingBridge = nil
                return true
            }
            return false
        }

        // Automatically transition musical suites cleanly after completing bar 31 of the ~2.5-minute movement
        let targetBars = Self.suiteBarsPerMovement(for: activeMovement)
        if producerMode.autoAdvancesSuite && movements.count > 1 && producerBarsInMovement >= targetBars && (producerNextBarIndex % SatieScore.barsPerForm == 0) {
            let outgoing = activeMovement
            producerMovementIdx = (producerMovementIdx + 1) % movements.count
            let incoming = movements[producerMovementIdx]
            producerBarsInMovement = 0
            switchMovementLocked(from: outgoing, to: incoming)
            producerPendingBridge = (outgoing, incoming)
            return producerEnqueueNextLocked()
        }

        let composed = SatieScore.composeBar(
            mode: activeMovement,
            barIndex: producerNextBarIndex,
            circadian: producerCircadian,
            intensity: producerIntensity,
            rng: &producerRNG,
            navigator: &producerOracle
        )
        if renderState.barQueue.enqueue(composed, movementModeIdx: activeIdx) {
            producerNextBarIndex += 1
            producerBarsInMovement += 1
            producerLastPitchClasses = composed.allowedPitchClasses
            return true
        }
        return false
    }

    /// Previews the incoming movement's first bar (without disturbing the real score state) so the bridge
    /// note sits in both keys.
    private func makeBridgeLocked(from outgoing: FocusSoundscape, to incoming: FocusSoundscape, circadian: CircadianPhase) -> ComposedBar {
        var previewRNG = SeededRNG(seed: producerSeed)
        var previewNav = ScoreOracleNavigator()
        previewNav.reset(mode: incoming)
        let first = SatieScore.composeBar(mode: incoming, barIndex: 0, circadian: circadian, intensity: producerIntensity,
                                          rng: &previewRNG, navigator: &previewNav)
        return SatieScore.composeSuiteBridgeBar(from: outgoing, to: incoming, circadian: circadian,
                                                outgoingPitchClasses: producerLastPitchClasses, incomingFirstBar: first)
    }

    private func refillScoreQueueFromStart(
        mode: FocusSoundscape,
        circadian: CircadianPhase,
        intensity: SoundIntensity? = nil,
        seed: UInt32 = 42,
        startBar: Int? = 0
    ) {
        producerQueue.sync {
            // Only choosing a different channel starts its suite over. A new time of day, waking, an audio restart
            // or jumping within a movement all keep the movement that's playing.
            let modeChanged = (producerMode != mode)
            producerMode = mode
            producerCircadian = circadian
            if let intensity { producerIntensity = intensity }
            producerSeed = seed
            var startBar = startBar
            if modeChanged {
                // Circadian-aware opening movements:
                // - FOCUS: Soft Light by day, Soir d'Été at night
                // - GROOVE: Low Sun by day, After Hours at night
                if mode == .focus && circadian == .night, let i = mode.suiteMovements.firstIndex(of: .soirDete) {
                    producerMovementIdx = i
                } else if mode == .groove && circadian == .night, let i = mode.suiteMovements.firstIndex(of: .velvet) {
                    producerMovementIdx = i
                } else {
                    producerMovementIdx = 0
                }
                producerBarsInMovement = 0
                producerPendingBridge = nil
                producerMovementResume.removeAll()
                startBar = 0
            }
            let movements = mode.suiteMovements
            let activeMovement = movements[producerMovementIdx % movements.count]
            StudioSampleBank.shared.prepare(for: activeMovement)
            let activeIdx = FocusSoundscape.allCases.firstIndex(of: activeMovement) ?? 0
            renderState.movementModeAtom.store(activeIdx, ordering: .releasing)
            if let startBar {
                producerNextBarIndex = startBar
                producerOracle.reset(mode: activeMovement)
            }
            producerRNG = SeededRNG(seed: seed)
            renderState.barQueue.clearProducerSide()
            for _ in 0..<10 {
                _ = producerEnqueueNextLocked()
            }
        }
    }

    private func startProducerTimerLocked() {
        guard producerTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: producerQueue)
        timer.schedule(deadline: .now() + .milliseconds(300), repeating: .milliseconds(300))
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            while self.renderState.barQueue.availableCount < 10 {
                if !self.producerEnqueueNextLocked() { break }
            }
        }
        timer.resume()
        producerTimer = timer
    }

    private func stopProducerTimerLocked() {
        producerTimer?.cancel()
        producerTimer = nil
    }

    @discardableResult
    public func start(mode: FocusSoundscape? = nil) -> Bool {
        let targetMode = mode ?? currentMode
        let targetPhase = CircadianPhase.current()
        if let idx = FocusSoundscape.allCases.firstIndex(of: targetMode) {
            renderState.modeAtom.store(idx, ordering: .releasing)
        }
        renderState.circadianAtom.store(targetPhase.rawValue, ordering: .releasing)
        setDucked(false)

        lifecycleLock.lock()
        defer { lifecycleLock.unlock() }

        // Same channel: carry on with its movement (after a pause, an audio route change or wake).
        // A different channel starts its suite from the top (handled inside the refill).
        if !isEngineRunning || !engine.isRunning {
            refillScoreQueueFromStart(mode: targetMode, circadian: targetPhase, startBar: nil)
            renderState.scoreResetAtom.store(1, ordering: .releasing)
        } else if targetMode != producerMode || targetPhase != producerCircadian {
            refillScoreQueueFromStart(mode: targetMode, circadian: targetPhase, startBar: nil)
            renderState.scoreResetAtom.store(1, ordering: .releasing)
        }

        startProducerTimerLocked()
        renderState.isActiveAtom.store(1, ordering: .releasing)
        if isEngineRunning && engine.isRunning { return true }

        do {
            #if os(iOS) || os(tvOS) || os(visionOS)
            // Activate Apple audio session BEFORE attaching/connecting graph so output node negotiates cleanly
            try configureAndActivateSessionLocked()
            #endif

            let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
            if sourceNode == nil {
                let state = self.renderState
                let rb = self.ringBuffer
                let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
                    let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
                    guard abl.count >= 2,
                          let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
                          let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) else {
                        return noErr
                    }
                    let frames = Int(frameCount)
                    state.render(outL: outL, outR: outR, frames: frames, sampleRate: 48_000, allowSyncFallback: false)
                    if state.isAudibleOutput {
                        rb.writePlanar(leftSrc: outL, rightSrc: outR, frameCount: frames)
                    }
                    return noErr
                }
                sourceNode = node
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
            }

            engine.prepare()
            try engine.start()
            isEngineRunning = true
            Log.audio.info("Satie Audio Engine v3 started (mode=\(self.currentMode.shortLabel, privacy: .public), circadian=\(targetPhase.label, privacy: .public))")
            return true
        } catch {
            renderState.isActiveAtom.store(0, ordering: .releasing)
            stopProducerTimerLocked()
            isEngineRunning = false
            Log.audio.error("Satie synth failed to start: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    public func stop() {
        renderState.isActiveAtom.store(0, ordering: .releasing)
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.55) { [weak self] in
            guard let self else { return }
            self.lifecycleLock.lock()
            defer { self.lifecycleLock.unlock() }
            if self.renderState.isActiveAtom.load(ordering: .acquiring) == 0 && self.isEngineRunning {
                self.engine.pause()
                self.stopProducerTimerLocked()
                self.isEngineRunning = false
                #if os(iOS) || os(tvOS) || os(visionOS)
                self.deactivateSessionIfIdleLocked()
                #endif
            }
        }
    }

    public func stopImmediately() {
        renderState.isActiveAtom.store(0, ordering: .releasing)
        lifecycleLock.lock()
        defer { lifecycleLock.unlock() }
        stopProducerTimerLocked()
        if isEngineRunning {
            engine.stop()
            isEngineRunning = false
        }
        #if os(iOS) || os(tvOS) || os(visionOS)
        deactivateSessionIfIdleLocked()
        #endif
    }

    /// Deterministic offline synthesis helper used by unit tests & audiophile psychoacoustic benchmarks.
    public static func renderOfflineTestBlock(
        mode: FocusSoundscape,
        circadian: CircadianPhase = .afternoon,
        frames: Int = 4096,
        ducked: Bool = false,
        warmupFrames: Int = 24_000,
        seed: UInt32 = 42,
        sessionProgress: Float = -1.0
    ) -> (left: [Float], right: [Float]) {
        for movement in mode.suiteMovements { StudioSampleBank.shared.prepare(for: movement) }
        let state = FocusRenderState(seed: seed)
        state.modeAtom.store(FocusSoundscape.allCases.firstIndex(of: mode) ?? 0, ordering: .releasing)
        state.circadianAtom.store(circadian.rawValue, ordering: .releasing)
        state.sessionProgressBitsAtom.store(sessionProgress.bitPattern, ordering: .releasing)
        state.volumeBitsAtom.store(Float(0.75).bitPattern, ordering: .releasing)
        state.isActiveAtom.store(1, ordering: .releasing)
        state.isDuckedAtom.store(ducked ? 1 : 0, ordering: .releasing)
        state.scoreResetAtom.store(1, ordering: .releasing)

        var warmL = [Float](repeating: 0, count: 512)
        var warmR = [Float](repeating: 0, count: 512)
        let warmBlocks = max(0, warmupFrames / 512)
        for _ in 0..<warmBlocks {
            warmL.withUnsafeMutableBufferPointer { lb in
                warmR.withUnsafeMutableBufferPointer { rb in
                    state.render(outL: lb.baseAddress!, outR: rb.baseAddress!, frames: 512, sampleRate: 48_000, allowSyncFallback: true)
                }
            }
        }

        var l = [Float](repeating: 0, count: frames)
        var r = [Float](repeating: 0, count: frames)
        let chunk = 2048
        var offset = 0
        while offset < frames {
            let n = min(chunk, frames - offset)
            l.withUnsafeMutableBufferPointer { lb in
                r.withUnsafeMutableBufferPointer { rb in
                    state.render(
                        outL: lb.baseAddress!.advanced(by: offset),
                        outR: rb.baseAddress!.advanced(by: offset),
                        frames: n,
                        sampleRate: 48_000,
                        allowSyncFallback: true
                    )
                }
            }
            offset += n
        }
        return (l, r)
    }
}

// MARK: - Dual-LFO Stereo Analog Chorus (Juno-60 / Soft Light Depth)

private struct StereoChorus {
    private var bufL: [Float]
    private var bufR: [Float]
    private var writeIdx: Int = 0
    private var phase1: Double = 0
    private var phase2: Double = 0.37
    private let cap: Int = 4096

    init() {
        self.bufL = [Float](repeating: 0, count: 4096)
        self.bufR = [Float](repeating: 0, count: 4096)
    }

    @inline(__always)
    mutating func process(_ inL: Float, _ inR: Float, dt: Double, sampleRate: Double, depthSec: Double, amount: Float) -> (Float, Float) {
        bufL[writeIdx] = inL
        bufR[writeIdx] = inR

        phase1 += 0.48 * dt; if phase1 >= 1.0 { phase1 -= 1.0 }
        phase2 += 0.67 * dt; if phase2 >= 1.0 { phase2 -= 1.0 }

        let d1 = (0.0125 + depthSec * sin(phase1 * 2.0 * Double.pi)) * sampleRate
        let d2 = (0.0172 + depthSec * sin(phase2 * 2.0 * Double.pi)) * sampleRate

        let wL = readFrac(bufL, delay: d1) + readFrac(bufL, delay: d2)
        let wR = readFrac(bufR, delay: d2) + readFrac(bufR, delay: d1)

        writeIdx = (writeIdx + 1) & (cap - 1)
        return (inL + wL * amount * 0.5, inR + wR * amount * 0.5)
    }

    @inline(__always)
    private func readFrac(_ buf: [Float], delay: Double) -> Float {
        let pos = Double(writeIdx) - delay
        let i0 = Int(floor(pos)) & (cap - 1)
        let i1 = (i0 + 1) & (cap - 1)
        let frac = Float(pos - floor(pos))
        return buf[i0] + (buf[i1] - buf[i0]) * frac
    }

    mutating func clear() {
        for i in 0..<cap { bufL[i] = 0; bufR[i] = 0 }
    }
}

// MARK: - Lock-Free Real-Time Audio Render State (Zero Allocations in Live Render)

private final class FocusRenderState: @unchecked Sendable {
    let isActiveAtom = Atomic<Int>(0)
    let isDuckedAtom = Atomic<Int>(0)
    let modeAtom = Atomic<Int>(0)
    let circadianAtom = Atomic<Int>(1)
    let intensityAtom = Atomic<Int>(1)        // 0 = still, 1 = flow, 2 = deep
    let maskingBedAtom = Atomic<Int>(0)       // 0 = off, 1 = rain, 2 = brown
    let sessionProgressBitsAtom = Atomic<UInt32>(Float(-1.0).bitPattern)
    let biofeedbackBreathBitsAtom = Atomic<UInt32>(Float(0.0).bitPattern)
    let volumeBitsAtom = Atomic<UInt32>(Float(0.65).bitPattern)
    let chimeTriggerAtom = Atomic<Int>(0)
    let wakeResetAtom = Atomic<Int>(0)
    let scoreResetAtom = Atomic<Int>(0)
    let softReseedAtom = Atomic<Int>(0)
    let telemetryPackedAtom = Atomic<UInt64>(0)
    let repertoirePieceAtom = Atomic<Int>(-1)
    let movementModeAtom = Atomic<Int>(-1)

    let barQueue = LockFreeBarQueue()
    let visualRing = VisualNoteRing()
    private var lastVisualChordIdx: Int = -1

    private let bank = TimbreBank()
    private let sampleBank = StudioSampleBank.shared
    private var noiseRNG: FastNoiseRNG
    private var offlineScoreRNG: SeededRNG
    private var offlineOracle = ScoreOracleNavigator()
    private var offlineNextBarIndex: Int = 0

    // Pre-allocated instrument voice pools (zero heap allocations during rendering)
    private var samplerVoices: [AcousticSamplerVoice]
    private var nextSamplerSlot = 0

    /// A voice for the next sampled note: a free one if any (searching from where the last search ended), else the
    /// voice furthest into its fade-out. Never steals a note that is still being held while a quieter one exists.
    @inline(__always)
    private func claimSamplerSlot() -> Int {
        let count = samplerVoices.count
        var best = nextSamplerSlot % count
        var bestScore = -1.0
        for k in 0..<count {
            let i = (nextSamplerSlot + k) % count
            let score = samplerVoices[i].stealScore
            if score == .infinity { best = i; break }
            if score > bestScore { bestScore = score; best = i }
        }
        nextSamplerSlot = (best + 1) % count
        return best
    }

    private var bells = [VactrolBellVoice](repeating: VactrolBellVoice(), count: 16)
    private var nextBellSlot = 0

    private var feltPianos: [FeltPianoVoice]
    private var nextPianoSlot = 0

    private var analogs = [AnalogHypnoticVoice](repeating: AnalogHypnoticVoice(), count: 16)
    private var nextAnalogSlot = 0

    private var glassBowls = [CrystalGlassBowlVoice](repeating: CrystalGlassBowlVoice(), count: 10)
    private var nextBowlSlot = 0

    private var strings = [EnsembleStringVoice](repeating: EnsembleStringVoice(), count: 10)
    private var nextStringSlot = 0

    private var pads = [JustIntonationPadBassVoice](repeating: JustIntonationPadBassVoice(), count: 16)
    private var nextPadSlot = 0

    // Active bar slot (copied in place from LockFreeBarQueue — zero allocations)
    private var hasCurrentBar: Bool = false
    private var currentBar = PrecomposedBarSlot()
    private var currentBarStartSec: Double = 0
    private var barBellCursor: Int = 0
    private var barSustainCursor: Int = 0
    private var clockSec: Double = 0
    private var activeModeIdx: Int = -1
    private var activeCircadianRaw: Int = -1

    // Studio modular, granular, binaural & acoustic chamber buses
    private var rings = RingsModalBank()
    private var beads = BeadsGranularCloud()
    private var binauralOrbit = BinauralOrbitBus()
    private var figureTapeEcho = TapeSpaceEcho()
    private var melodyTapeEcho = TapeSpaceEcho()
    private var figureChorus = StereoChorus()
    private var melodyChorus = StereoChorus()
    private var stringChorus = StereoChorus()
    private var space = StudioAcousticSpace()
    private var studioRain = StudioRainPlayer()
    private var courtyardRain: StochasticRainField
    private var velvetBrown = VelvetBrownNoise()
    private var rainEngine = PhysicalRainEngine()
    private var grooveEngine = HypnoticGrooveEngine()
    private var drumKit = GrooveDrumKit()
    private var bassGuitar = FlatwoundBass()
    private var electricPiano = SuitcaseElectricPiano()
    private var drumTopLpL = CytomicSVF(cutoffHz: 6200, q: 0.6)
    private var grooveMudL = GrooveBiquad()
    private var grooveMudR = GrooveBiquad()
    private var groovePresenceL = GrooveBiquad()
    private var groovePresenceR = GrooveBiquad()
    private var groovePresenceRate: Double = 0
    private var satiePresenceL = GrooveBiquad()
    private var satiePresenceR = GrooveBiquad()
    private var satiePresenceRate: Double = 0
    private var chamberMudL = GrooveBiquad()
    private var chamberMudR = GrooveBiquad()
    private var chamberPresenceL = GrooveBiquad()
    private var chamberPresenceR = GrooveBiquad()
    private var chamberEqRate: Double = 0
    private var drumTopLpR = CytomicSVF(cutoffHz: 6200, q: 0.6)
    private var deepMeditation: DeepMeditationEngine
    private var masterBus = AudiophileMasterBus()

    // ZDF bus tone shapers
    private var strHpL = CytomicSVF(cutoffHz: 250, q: 0.707)
    private var strHpR = CytomicSVF(cutoffHz: 250, q: 0.707)
    private var strLpL = CytomicSVF(cutoffHz: 5800, q: 0.65)
    private var strLpR = CytomicSVF(cutoffHz: 5800, q: 0.65)
    private var padLpL = CytomicSVF(cutoffHz: 1850, q: 0.72)
    private var padLpR = CytomicSVF(cutoffHz: 1850, q: 0.72)
    private var lastPadCutHz: Double = 1850

    // Session completion chime
    private var chimeVoiceA = VactrolBellVoice()
    private var chimeVoiceB = VactrolBellVoice()

    // Smooth gains
    private var activeGain: Float = 0
    private var duckGain: Float = 1
    private var dryTransitionGain: Float = 1
    private var smoothVol: Float = 0.65
    private var betaAmPhase: Double = 0
    private(set) var isAudibleOutput: Bool = false

    init(seed: UInt32 = 42) {
        let baseSeed = UInt64(seed) &* 0x9E3779B97F4A7C15 ^ 0xA5A5_5A5A
        self.noiseRNG = FastNoiseRNG(seed: baseSeed)
        self.offlineScoreRNG = SeededRNG(seed: seed)
        self.deepMeditation = DeepMeditationEngine(bank: StudioSampleBank.shared, seed: baseSeed ^ 0xD1AE_5A71)
        self.courtyardRain = StochasticRainField(bank: StudioSampleBank.shared, seed: baseSeed ^ 0xC007_7A7D)
        self.samplerVoices = (0..<48).map { _ in AcousticSamplerVoice() }
        self.feltPianos = (0..<8).map { _ in FeltPianoVoice() }
    }

    private func resetVoicesAndBuses() {
        for i in 0..<samplerVoices.count { samplerVoices[i].active = false }
        for i in 0..<bells.count { bells[i].active = false }
        for i in 0..<feltPianos.count { feltPianos[i].active = false }
        for i in 0..<analogs.count { analogs[i].active = false }
        for i in 0..<glassBowls.count { glassBowls[i].active = false }
        for i in 0..<strings.count { strings[i].active = false }
        for i in 0..<pads.count { pads[i].active = false }

        rings.clear()
        beads.clear()
        binauralOrbit.clear()
        figureTapeEcho.clear()
        melodyTapeEcho.clear()
        figureChorus.clear()
        melodyChorus.clear()
        stringChorus.clear()
        space.clear()
        studioRain.reset()
        courtyardRain.reset()
        velvetBrown.reset()
        grooveEngine.reset()
        drumKit.reset()
        bassGuitar.reset()
        electricPiano.reset()
        drumTopLpL.reset(); drumTopLpR.reset()
        groovePresenceL.reset(); groovePresenceR.reset()
        grooveMudL.reset(); grooveMudR.reset()
        chamberMudL.reset(); chamberMudR.reset()
        chamberPresenceL.reset(); chamberPresenceR.reset()
        deepMeditation.reset()
        masterBus.clear()
        strHpL.reset(); strHpR.reset()
        strLpL.reset(); strLpR.reset()
        padLpL.reset(); padLpR.reset()

        clockSec = 0
        betaAmPhase = 0
        currentBarStartSec = 0
        barBellCursor = 0
        barSustainCursor = 0
        hasCurrentBar = false
        offlineNextBarIndex = 0
        dryTransitionGain = 1.0
        visualRing.clear()
        lastVisualChordIdx = -1
    }

    /// Room-preserving acoustic crossfade: keeps the 8x8 FDN hall and Beads granular cloud ringing
    /// so the previous soundscape dissolves organically into the next without a hard cut or click.
    private func softModeTransition() {
        for i in 0..<analogs.count { analogs[i].active = false }
        for i in 0..<pads.count { pads[i].active = false }
        for i in 0..<strings.count { strings[i].active = false }
        for i in 0..<samplerVoices.count where samplerVoices[i].isSustainedLayer {
            samplerVoices[i].active = false
        }
        grooveEngine.reset()
        drumKit.reset()
        bassGuitar.reset()
        electricPiano.reset()
        deepMeditation.reset()
        dryTransitionGain = 0.0 // ramps smoothly 0 -> 1 over ~220ms while reverb/Beads carry the tail
        clockSec = 0
        betaAmPhase = 0
        currentBarStartSec = 0
        barBellCursor = 0
        barSustainCursor = 0
        hasCurrentBar = false
        offlineNextBarIndex = 0
    }

    @inline(__always)
    private func pullNextBar(mode: FocusSoundscape, circadian: CircadianPhase, allowSyncFallback: Bool) {
        if barQueue.dequeue(into: &currentBar) {
            hasCurrentBar = true
            barBellCursor = 0
            barSustainCursor = 0
            repertoirePieceAtom.store(currentBar.repertoirePiece, ordering: .relaxed)
            movementModeAtom.store(currentBar.movementModeIdx, ordering: .releasing)
            if currentBar.chordIndex != lastVisualChordIdx {
                lastVisualChordIdx = currentBar.chordIndex
                visualRing.recordChordChange(clockSec: clockSec)
            }
            return
        }
        if allowSyncFallback {
            let composed = SatieScore.composeBar(
                mode: mode,
                barIndex: offlineNextBarIndex,
                circadian: circadian,
                rng: &offlineScoreRNG,
                navigator: &offlineOracle
            )
            offlineNextBarIndex += 1
            let mIdx = FocusSoundscape.allCases.firstIndex(of: mode) ?? 0
            currentBar.populate(from: composed, movementModeIdx: mIdx)
            movementModeAtom.store(mIdx, ordering: .releasing)
            hasCurrentBar = true
            barBellCursor = 0
            barSustainCursor = 0
        }
    }

    func render(
        outL: UnsafeMutablePointer<Float>,
        outR: UnsafeMutablePointer<Float>,
        frames: Int,
        sampleRate: Double,
        allowSyncFallback: Bool
    ) {
        let wantActive = isActiveAtom.load(ordering: .acquiring) != 0
        let wantDucked = isDuckedAtom.load(ordering: .acquiring) != 0
        let modeIdx = max(0, min(FocusSoundscape.allCases.count - 1, modeAtom.load(ordering: .acquiring)))
        let mode = FocusSoundscape.allCases[modeIdx]
        let circadianRaw = circadianAtom.load(ordering: .acquiring)
        let circadian = CircadianPhase(rawValue: circadianRaw) ?? .afternoon
        let intensityRaw = max(0, min(2, intensityAtom.load(ordering: .acquiring)))
        let intensity: SoundIntensity = intensityRaw == 0 ? .still : (intensityRaw == 2 ? .deep : .flow)
        let maskingRaw = max(0, min(2, maskingBedAtom.load(ordering: .acquiring)))
        let maskingBed: MaskingBed = maskingRaw == 1 ? .rain : (maskingRaw == 2 ? .brown : .off)
        let isDeepMeditation = (mode == .dive)
        let sessionProg = Float(bitPattern: sessionProgressBitsAtom.load(ordering: .acquiring))
        let bioBreathRaw = Float(bitPattern: biofeedbackBreathBitsAtom.load(ordering: .acquiring))
        let bioBreathOverride: Double? = (bioBreathRaw >= 4.2 && bioBreathRaw <= 9.0) ? Double(bioBreathRaw) : nil
        let targetVol = Float(bitPattern: volumeBitsAtom.load(ordering: .acquiring))

        // Session-Arc Audio Choreography: Arrival (0..12%) -> Deep Lock (12..88%) -> Soft Landing (88..100%)
        let arcBrightness: Double
        let arcGainScale: Float
        if sessionProg >= 0.0 && sessionProg <= 1.0 {
            let p = Double(sessionProg)
            if p < 0.12 {
                let t = AudioMath.smoothstep(p / 0.12)
                arcBrightness = 0.72 + 0.28 * t
                arcGainScale = Float(0.84 + 0.16 * t)
            } else if p > 0.88 {
                let t = AudioMath.smoothstep((1.0 - p) / 0.12)
                arcBrightness = 0.50 + 0.50 * t
                arcGainScale = Float(0.76 + 0.24 * t)
            } else {
                arcBrightness = 1.0
                arcGainScale = 1.0
            }
        } else {
            arcBrightness = 1.0
            arcGainScale = 1.0
        }

        // Intensity / Modulation-Depth live multipliers (STILL / FLOW / DEEP)
        let intBrightScale: Double = intensity == .still ? 0.68 : (intensity == .deep ? 1.24 : 1.0)
        let intCloudScale: Float   = intensity == .still ? 0.62 : (intensity == .deep ? 1.28 : 1.0)
        let intGrooveScale: Float  = intensity == .still ? 0.45 : (intensity == .deep ? 1.22 : 1.0)

        if chimeTriggerAtom.exchange(0, ordering: .acquiring) != 0 {
            chimeVoiceA.trigger(
                event: ScoredBellEvent(kind: .melody, at: 0, midi: 69, duration: 2.4, velocity: 0.72, level: 0.16, pan: -0.18),
                rng: &noiseRNG,
                sampleRate: sampleRate
            )
            chimeVoiceB.trigger(
                event: ScoredBellEvent(kind: .melody, at: 0, midi: 76, duration: 2.8, velocity: 0.66, level: 0.14, pan: 0.18),
                rng: &noiseRNG,
                sampleRate: sampleRate
            )
        }

        if wakeResetAtom.exchange(0, ordering: .acquiring) != 0 && wantActive {
            activeGain = 0
            resetVoicesAndBuses()
            activeModeIdx = modeIdx
            activeCircadianRaw = circadianRaw
            pullNextBar(mode: mode, circadian: circadian, allowSyncFallback: allowSyncFallback)
        }

        if softReseedAtom.exchange(0, ordering: .acquiring) != 0 && wantActive {
            // Smooth musical phrase pivot: keeps reverb & granular tails blooming while loading fresh seed bar
            currentBarStartSec = clockSec
            if isDeepMeditation {
                deepMeditation.reset(seed: noiseRNG.nextUInt64())
            } else {
                pullNextBar(mode: mode, circadian: circadian, allowSyncFallback: allowSyncFallback)
            }
        }

        if scoreResetAtom.exchange(0, ordering: .acquiring) != 0 || (wantActive && (modeIdx != activeModeIdx || circadianRaw != activeCircadianRaw)) {
            let wasAlreadyActive = (activeModeIdx >= 0 && activeGain > 0.05)
            activeModeIdx = modeIdx
            activeCircadianRaw = circadianRaw
            if wasAlreadyActive {
                softModeTransition()
            } else {
                resetVoicesAndBuses()
            }
            pullNextBar(mode: mode, circadian: circadian, allowSyncFallback: allowSyncFallback)
        }

        if wantActive && !hasCurrentBar {
            pullNextBar(mode: mode, circadian: circadian, allowSyncFallback: allowSyncFallback)
        }

        // Resolve live movement mode inside multi-movement suites (e.g. FOCUS -> Soft Light / Late Light / Soir d'Été / Loops)
        let activeMode: FocusSoundscape = (hasCurrentBar && currentBar.movementModeIdx >= 0 && currentBar.movementModeIdx < FocusSoundscape.allCases.count)
            ? FocusSoundscape.allCases[currentBar.movementModeIdx]
            : mode
        let targetActiveGain: Float = wantActive ? 1.0 : 0.0
        let targetDuckGain: Float = wantDucked ? 0.0 : 1.0
        let dt = 1.0 / sampleRate
        let spb = SatieScore.secondsPerBeat(for: activeMode)

        // Eno prime-cycle macro modulation parameters (smoothed per block)
        let filterHorizon = hasCurrentBar ? currentBar.macroFilterHorizon : 0.75
        let spaceBloom    = hasCurrentBar ? currentBar.macroSpaceBloom : 0.55
        let resBoost      = hasCurrentBar ? currentBar.macroResonance : 0.45

        let targetPadCut = (activeMode == .pulse ? 1050.0 : 1450.0) + filterHorizon * (activeMode == .pulse ? 1050.0 : 1100.0)
        if abs(targetPadCut - lastPadCutHz) > 25.0 {
            lastPadCutHz = targetPadCut
            let padQ = (activeMode == .pulse) ? (0.76 + 0.28 * resBoost) : 0.72
            padLpL.set(cutoffHz: targetPadCut, q: padQ, sampleRate: sampleRate)
            padLpR.set(cutoffHz: targetPadCut, q: padQ, sampleRate: sampleRate)
        }

        // Mode-calibrated studio acoustic chamber & tape echo parameters
        let preDelayMs: Double
        let roomDecay: Float
        let roomDampLP: Float
        let roomWet: Float
        let erMix: Float
        let tapeToneHz: Double
        let tapeWowMs: Double
        let figEchoSend: Float
        let melEchoSend: Float

        switch activeMode {
        case .loops, .furniture, .gymnopedies, .gnossiennes, .sarabandes, .debussy, .faure, .scriabin:
            // A quiet concert room: long, soft tail, almost no echo
            preDelayMs = 22.0
            roomDecay = Float(0.88 + 0.03 * spaceBloom)
            roomDampLP = 0.30
            roomWet = 0.30
            erMix = 0.30
            tapeToneHz = 3200.0
            tapeWowMs = 0.8
            figEchoSend = 0.04
            melEchoSend = 0.10
        case .focus, .lateLight, .creek, .mossGarden:
            preDelayMs = (activeMode == .mossGarden) ? 24.0 : 18.0
            roomDecay = Float((activeMode == .mossGarden ? 0.87 : 0.83) + 0.03 * spaceBloom)
            roomDampLP = 0.36
            roomWet = (activeMode == .mossGarden) ? 0.38 : 0.34
            erMix = 0.32
            tapeToneHz = 3600.0
            tapeWowMs = 1.05
            figEchoSend = (activeMode == .creek) ? 0.16 : 0.22
            melEchoSend = 0.24
        case .soirDete:
            // Impressionist salon: warm concert-room bloom, lighter tape echo so piano & harp stay limpid
            preDelayMs = 20.0
            roomDecay = Float(0.86 + 0.03 * spaceBloom)
            roomDampLP = 0.34
            roomWet = 0.36
            erMix = 0.32
            tapeToneHz = 3400.0
            tapeWowMs = 0.95
            figEchoSend = 0.16
            melEchoSend = 0.20
        case .pulse, .nightDrive, .blackCircuit:
            preDelayMs = 14.0
            roomDecay = Float((activeMode == .nightDrive ? 0.84 : 0.80) + 0.03 * spaceBloom)
            roomDampLP = 0.36
            roomWet = activeMode == .nightDrive ? 0.30 : 0.26
            erMix = 0.28
            tapeToneHz = activeMode == .blackCircuit ? 2600.0 : 3100.0
            tapeWowMs = 0.85
            figEchoSend = activeMode == .nightDrive ? 0.18 : 0.22
            melEchoSend = 0.26
        case .rain:
            preDelayMs = 24.0
            roomDecay = Float(0.86 + 0.03 * spaceBloom)
            roomDampLP = 0.32
            roomWet = 0.38
            erMix = 0.34
            tapeToneHz = 2800.0
            tapeWowMs = 1.35
            figEchoSend = 0.16
            melEchoSend = 0.28
        case .drift:
            preDelayMs = 26.0
            roomDecay = Float(0.88 + 0.03 * spaceBloom)
            roomDampLP = 0.30
            roomWet = 0.42
            erMix = 0.42 // Rich Tokyo wooden listening hall early reflections
            tapeToneHz = 2300.0
            tapeWowMs = 1.45
            figEchoSend = 0.14
            melEchoSend = 0.20
        case .groove:
            preDelayMs = 16.0
            roomDecay = Float(0.80 + 0.03 * spaceBloom)
            roomDampLP = 0.36
            roomWet = 0.22
            erMix = 0.28
            tapeToneHz = 3800.0
            tapeWowMs = 1.0
            figEchoSend = 0.10
            melEchoSend = 0.22
        case .velvet:
            // Intimate midnight velvet lounge: darker lush hall for Harmon-mute horn & syrupy Rhodes
            preDelayMs = 22.0
            roomDecay = Float(0.85 + 0.03 * spaceBloom)
            roomDampLP = 0.32
            roomWet = 0.30
            erMix = 0.34
            tapeToneHz = 2700.0
            tapeWowMs = 1.25
            figEchoSend = 0.14
            melEchoSend = 0.24
        case .still, .dive:
            preDelayMs = 28.0
            roomDecay = Float(0.89 + 0.03 * spaceBloom)
            roomDampLP = 0.28
            roomWet = 0.44
            erMix = 0.38
            tapeToneHz = 2100.0
            tapeWowMs = 1.20
            figEchoSend = 0.12
            melEchoSend = 0.18
        }

        let baseAirHz: Double
        switch circadian {
        case .morning:   baseAirHz = 9400.0
        case .afternoon: baseAirHz = 8600.0
        case .night:     baseAirHz = 6400.0
        }
        let airCeilingHz = max(2600.0, min(11000.0, baseAirHz * intBrightScale * arcBrightness))

        let figDelayL = 0.75 * spb
        let figDelayR = 0.75 * spb * 1.014 // Slight stereo head offset for natural width
        let melDelayL = 1.50 * spb
        let melDelayR = 1.50 * spb * 0.986

        let activeStep: Float = wantActive ? 0.00018 : 0.00032
        let duckStep: Float   = wantDucked ? 0.00028 : 0.00009
        var blockPeak: Float = 0
        var lastMedBreath: Float = 0.5
        var lastMedDepth: Float = 0.0
        var lastMedDeltaHz: Float = 0.0

        for i in 0..<frames {
            activeGain += (targetActiveGain - activeGain) * activeStep
            duckGain += (targetDuckGain - duckGain) * duckStep
            dryTransitionGain += (1.0 - dryTransitionGain) * 0.00028 // ~220ms silky dry-bus bloom on mode switch
            smoothVol += (targetVol - smoothVol) * 0.0006

            let masterEnv = activeGain * duckGain
            if masterEnv < 0.0001 && !chimeVoiceA.active && !chimeVoiceB.active {
                outL[i] = 0
                outR[i] = 0
                continue
            }

            if isDeepMeditation {
                clockSec += dt
                let med = deepMeditation.step(
                    elapsedSec: clockSec,
                    circadian: circadian,
                    intensity: intensity,
                    sessionProgress: sessionProg,
                    biofeedbackBreathBPM: bioBreathOverride,
                    masterScale: masterEnv * smoothVol * arcGainScale,
                    dt: dt,
                    sampleRate: sampleRate,
                    sineTable: bank.sineTable
                )
                lastMedBreath = med.breath01
                lastMedDepth = med.depth01
                lastMedDeltaHz = med.binauralDeltaHz
                if let strike = med.strike {
                    visualRing.recordNote(
                        midi: strike.midi,
                        pan: Double(strike.pan),
                        velocity: Double(strike.velocity),
                        kind: strike.isRinBell ? 2 : 1,
                        clockSec: clockSec
                    )
                }

                var dL = med.dryL
                var dR = med.dryR
                if maskingBed == .brown {
                    let (bL, bR) = velvetBrown.step(clockSec: clockSec, brightnessScale: intBrightScale * arcBrightness, sampleRate: sampleRate)
                    dL += bL * 0.65
                    dR += bR * 0.65
                }

                let (wetL, wetR) = space.process(
                    med.revInL * dryTransitionGain,
                    med.revInR * dryTransitionGain,
                    preDelayMs: 34.0,
                    decay: 0.908,
                    dampLP: 0.34,
                    dampHP: 0.025,
                    erMix: 0.36,
                    modScale: 1.04,
                    dt: dt,
                    sampleRate: sampleRate
                )
                let mL = dL * dryTransitionGain + wetL * 0.56
                let mR = dR * dryTransitionGain + wetR * 0.56

                // Calibrated makeup to match Classic STILL RMS (~ -19.0 dBFS at 75% volume)
                let diveMakeup: Float = 5.4
                var (finalL, finalR) = masterBus.process(
                    mL, mR,
                    airCeilingHz: min(airCeilingHz, 8200.0),
                    stereoWidthBoost: 0.10,
                    outputGain: diveMakeup * masterEnv * smoothVol * arcGainScale,
                    postMatrixInjectL: med.postMatrixL,
                    postMatrixInjectR: med.postMatrixR,
                    sampleRate: sampleRate
                )

                if chimeVoiceA.active || chimeVoiceB.active {
                    let (cAL, cAR) = chimeVoiceA.step(dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable, noise: &noiseRNG)
                    let (cBL, cBR) = chimeVoiceB.step(dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable, noise: &noiseRNG)
                    finalL = tanh((finalL + (cAL + cBL) * 1.25) / 0.94) * 0.94
                    finalR = tanh((finalR + (cAR + cBR) * 1.25) / 0.94) * 0.94
                }

                outL[i] = finalL
                outR[i] = finalR
                blockPeak = max(blockPeak, abs(finalL), abs(finalR))
                continue
            }

            // 0. Sample-accurate zero-allocation event dispatch from pre-composed bar slot
            if hasCurrentBar {
                let relTime = clockSec - currentBarStartSec
                while barBellCursor < currentBar.bellCount && currentBar.bells[barBellCursor].at <= relTime {
                    let ev = currentBar.bells[barBellCursor]
                    let evKindCode: Int = (ev.kind == .melody) ? 1 : (ev.kind == .glint ? 2 : (ev.kind == .bass ? 3 : 0))
                    if ev.kind != .drum {
                        visualRing.recordNote(midi: ev.midi, pan: ev.pan, velocity: ev.velocity, kind: evKindCode, clockSec: clockSec)
                    }
                    let root = currentBar.rootMidi
                    switch activeMode {
                    case .loops, .furniture, .gymnopedies, .gnossiennes, .sarabandes, .debussy, .faure, .scriabin:
                        // The composer's own notes on an open piano (accompaniment softer than the melody), with a faint
                        // electric-piano sheen on the melody for a modern, synthetic edge
                        if sampleBank.isAvailable {
                            let isMelody = ev.kind == .melody
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: .piano, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * (isMelody ? 1.7 : (ev.kind == .bass ? 1.6 : 1.45)), pan: ev.pan,
                                feltMuffle: false, justSweeten: false, sustainedLayer: false, narrowLow: true,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                            if isMelody && ev.duration > 0.45 {
                                electricPiano.trigger(midi: ev.midi, duration: ev.duration, velocity: ev.velocity * 0.75,
                                                      gain: 0.05, pan: 0.22, rng: &noiseRNG, sampleRate: sampleRate)
                            }
                        } else {
                            bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                            nextBellSlot = (nextBellSlot + 1) % bells.count
                        }
                    case .focus, .lateLight:
                        // Kankyō Acoustic: Real CC0 Soft Vibraphone + Velvet Felt Piano + Concert Harp glints
                        if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID
                            let felt: Bool
                            let scale: Double
                            switch ev.kind {
                            case .figure:
                                inst = (barBellCursor % 3 == 0) ? .piano : .vibe
                                felt = (inst == .piano)
                                scale = (inst == .piano) ? 1.55 : 1.35
                            case .melody:
                                inst = .piano
                                felt = false
                                scale = 1.78
                            case .glint, .comp, .bass, .drum:
                                inst = .harp
                                felt = false
                                scale = 1.65
                            }
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * scale, pan: ev.pan,
                                feltMuffle: felt, justSweeten: false, sustainedLayer: false,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else {
                            bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                            nextBellSlot = (nextBellSlot + 1) % bells.count
                        }

                    case .creek:
                        // Hiroshi Yoshimura 'GREEN' — Creek: real rosewood Marimba water motion + soft Vibraphone + Harp + Solo Flute
                        if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID
                            let scale: Double
                            let isWind: Bool
                            switch ev.kind {
                            case .figure: inst = .marimba; scale = 3.15; isWind = false
                            case .comp:   inst = .vibe;    scale = 1.65; isWind = false
                            case .glint:  inst = .harp;    scale = 1.95; isWind = false
                            case .melody: inst = .flute;   scale = 0.94; isWind = true
                            default:      inst = .marimba; scale = 2.40; isWind = false
                            }
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * scale, pan: ev.pan,
                                feltMuffle: false, justSweeten: isWind, sustainedLayer: isWind,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else {
                            bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                            nextBellSlot = (nextBellSlot + 1) % bells.count
                        }

                    case .mossGarden:
                        // Hiroshi Yoshimura 'GREEN' — Moss Garden: glassy electric-bell chords + felt piano + bowed wine glasses + clarinet
                        if ev.kind == .comp {
                            electricPiano.trigger(midi: ev.midi, duration: ev.duration, velocity: ev.velocity, gain: 0.24, pan: ev.pan, rng: &noiseRNG, sampleRate: sampleRate)
                        } else if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID
                            let felt: Bool
                            let scale: Double
                            let isWind: Bool
                            switch ev.kind {
                            case .melody: inst = .piano;    felt = true;  scale = 1.75; isWind = false
                            case .glint:  inst = .glass;    felt = false; scale = 1.48; isWind = true
                            case .bass:   inst = .clarinet; felt = false; scale = 1.48; isWind = true
                            default:      inst = .vibe;     felt = false; scale = 1.30; isWind = false
                            }
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * scale, pan: ev.pan,
                                feltMuffle: felt, justSweeten: isWind, sustainedLayer: isWind,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else {
                            bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                            nextBellSlot = (nextBellSlot + 1) % bells.count
                        }

                    case .soirDete:
                        // Impressionist Chamber Ensemble: Velvet Felt Piano rolled chords & water ripples,
                        // Open Piano cantabile melody, sweeping French Concert Harp, Solo Flute (expvib) & Clarinet
                        if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID
                            let felt: Bool
                            let scale: Double
                            let isWindLayer: Bool
                            switch ev.kind {
                            case .figure:
                                inst = .piano; felt = true; scale = 1.62; isWindLayer = false
                            case .melody:
                                inst = .piano; felt = false; scale = 1.92; isWindLayer = false
                            case .glint:
                                inst = .harp; felt = false; scale = 1.68; isWindLayer = false
                            case .comp:
                                inst = .flute; felt = false; scale = 1.52; isWindLayer = true
                            case .bass:
                                inst = .clarinet; felt = false; scale = 1.48; isWindLayer = true
                            case .drum:
                                inst = .harp; felt = false; scale = 1.40; isWindLayer = false
                            }
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * scale, pan: ev.pan,
                                feltMuffle: felt, justSweeten: isWindLayer, sustainedLayer: isWindLayer,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else {
                            bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                            nextBellSlot = (nextBellSlot + 1) % bells.count
                        }

                    case .pulse:
                        // Donato Dozzy × Wata Igarashi: PolyBLEP ZDF Analog + 3:4 Mutable Rings in 3D Binaural Orbit
                        if ev.kind == .glint {
                            if sampleBank.isAvailable {
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .harp, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: 0.9, level: ev.level * 2.1, pan: ev.pan,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            } else {
                                bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                                nextBellSlot = (nextBellSlot + 1) % bells.count
                            }
                        } else if ev.kind == .melody {
                            // Warm acoustic Concert Harp / Vibraphone polyrhythm (replaces stiff metallic modal pings)
                            if sampleBank.isAvailable {
                                let warmMidi = ev.midi > 76 ? ev.midi - 12 : ev.midi
                                let inst: AcousticInstrumentID = (barBellCursor % 2 == 0) ? .harp : .vibe
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: inst, midi: warmMidi, rootMidi: root,
                                    velocity: ev.velocity * 0.85, duration: max(0.65, ev.duration * 1.4),
                                    level: ev.level * (inst == .harp ? 1.55 : 1.35), pan: ev.pan,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            } else {
                                let structure = 0.08 + 0.14 * currentBar.macroResonance
                                let position = 0.18 + 0.24 * currentBar.macroSpaceBloom
                                rings.strike(
                                    midi: ev.midi, velocity: ev.velocity,
                                    structure: structure, brightness: 0.38 + 0.28 * currentBar.macroFilterHorizon,
                                    damping: 0.75 + 0.55 * currentBar.macroSpaceBloom, position: position,
                                    level: ev.level * 1.35, pan: ev.pan,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            }
                        } else {
                            analogs[nextAnalogSlot].trigger(
                                event: ev,
                                filterHorizon: currentBar.macroFilterHorizon,
                                resonanceBoost: currentBar.macroResonance,
                                isPluck: false,
                                rng: &noiseRNG,
                                sampleRate: sampleRate
                            )
                            nextAnalogSlot = (nextAnalogSlot + 1) % analogs.count
                            // Fuse warm real CC0 vibraphone body on accented steps so PULSE breathes acoustically
                            if sampleBank.isAvailable && (barBellCursor % 3 == 0) {
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .vibe, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity * 0.85, duration: ev.duration * 1.15,
                                    level: ev.level * 0.62, pan: ev.pan * 0.75,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            }
                        }

                    case .rain:
                        // Hiroshi Yoshimura 'Green': Real CC0 Vibraphone, Friction Wine Glasses & Concert Harp in Rain
                        if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID = (ev.kind == .glint) ? .harp : ((barBellCursor % 2 == 0) ? .vibe : .glass)
                            let scale: Double = (inst == .glass) ? 1.32 : (inst == .harp ? 1.85 : 1.50)
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * scale, pan: ev.pan,
                                feltMuffle: false, justSweeten: inst == .glass, sustainedLayer: false,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else {
                            glassBowls[nextBowlSlot].trigger(event: ev, rng: &noiseRNG)
                            nextBowlSlot = (nextBowlSlot + 1) % glassBowls.count
                        }

                    case .drift:
                        // Ryuichi Sakamoto '12' × Nils Frahm: Real CC0 Velvet Felt Upright Piano + Bowed Wine Glass
                        if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID = (ev.kind == .glint) ? .glass : .piano
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity, duration: ev.duration,
                                level: ev.level * (inst == .piano ? 2.15 : 1.60), pan: ev.pan,
                                feltMuffle: inst == .piano, justSweeten: inst == .glass, sustainedLayer: false,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else if ev.kind == .glint {
                            glassBowls[nextBowlSlot].trigger(event: ev, rng: &noiseRNG)
                            nextBowlSlot = (nextBowlSlot + 1) % glassBowls.count
                        } else {
                            feltPianos[nextPianoSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                            nextPianoSlot = (nextPianoSlot + 1) % feltPianos.count
                        }

                    case .still, .dive:
                        // Zero-Ego Study: Friction-Bowed Wine Glasses + Whisper Felt Piano (no melody hook, pure suspended field)
                        if sampleBank.isAvailable {
                            let inst: AcousticInstrumentID = (ev.kind == .glint) ? .glass : ((barBellCursor % 2 == 0) ? .piano : .glass)
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                velocity: ev.velocity * 0.82, duration: ev.duration * 1.2,
                                level: ev.level * (inst == .piano ? 1.45 : 1.65), pan: ev.pan,
                                feltMuffle: true, justSweeten: true, sustainedLayer: false,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                        } else {
                            glassBowls[nextBowlSlot].trigger(event: ev, rng: &noiseRNG)
                            nextBowlSlot = (nextBowlSlot + 1) % glassBowls.count
                        }

                    case .groove:
                        // Low Sun: Suitcase Rhodes, Upright Contrabass Pizz + Flatwound glue, real CC0 acoustic kit, vibe & harp
                        switch ev.kind {
                        case .drum:
                            if let drum = GrooveDrum(rawValue: ev.midi) {
                                let g: Float
                                switch drum {
                                case .kick: g = 0.37
                                case .snare: g = 0.26
                                case .ghostSnare: g = 0.21
                                case .rim: g = 0.25
                                case .shaker: g = 0.14
                                case .tightHat: g = 0.15
                                case .openHat: g = 0.17
                                }
                                drumKit.trigger(drum, velocity: ev.velocity, gain: g * intGrooveScale, pan: ev.pan, bank: sampleBank, rng: &noiseRNG, sampleRate: sampleRate)
                            }
                        case .bass:
                            if sampleBank.isAvailable {
                                // Monophonic release on previous upright contrabass pluck for clean woody groove articulation
                                for idx in 0..<samplerVoices.count where samplerVoices[idx].active && samplerVoices[idx].instrument == .contrabass {
                                    samplerVoices[idx].softRelease(tau: 0.055)
                                }
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .contrabass, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: 0.28, pan: 0.0,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                                // Gentle flatwound low-end sustain underneath the real upright pizzicato attack
                                bassGuitar.pluck(midi: ev.midi, duration: ev.duration, velocity: ev.velocity * 0.85, gain: 0.17, rng: &noiseRNG, sampleRate: sampleRate)
                            } else {
                                bassGuitar.pluck(midi: ev.midi, duration: ev.duration, velocity: ev.velocity, gain: 0.33, rng: &noiseRNG, sampleRate: sampleRate)
                            }
                        case .comp, .figure:
                            electricPiano.trigger(midi: ev.midi, duration: ev.duration, velocity: ev.velocity, gain: 0.28, pan: ev.pan, rng: &noiseRNG, sampleRate: sampleRate)
                        case .melody, .glint:
                            if sampleBank.isAvailable {
                                let inst: AcousticInstrumentID = ev.kind == .melody ? .vibe : .harp
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: ev.level * 1.85, pan: ev.pan,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            } else {
                                bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                                nextBellSlot = (nextBellSlot + 1) % bells.count
                            }
                        }
                    case .velvet:
                        // After Hours (VELVET): slow-burn 12/8 Rhodes, upright bass, late cross-stick/snare, Miles Harmon-mute trumpet
                        switch ev.kind {
                        case .drum:
                            if let drum = GrooveDrum(rawValue: ev.midi) {
                                let g: Float
                                switch drum {
                                case .kick: g = 0.36
                                case .snare: g = 0.22
                                case .ghostSnare: g = 0.16
                                case .rim: g = 0.24
                                case .shaker: g = 0.10
                                case .tightHat: g = 0.12
                                case .openHat: g = 0.14
                                }
                                drumKit.trigger(drum, velocity: ev.velocity, gain: g * intGrooveScale, pan: ev.pan, bank: sampleBank, rng: &noiseRNG, sampleRate: sampleRate)
                            }
                        case .bass:
                            if sampleBank.isAvailable {
                                for idx in 0..<samplerVoices.count where samplerVoices[idx].active && samplerVoices[idx].instrument == .contrabass {
                                    samplerVoices[idx].softRelease(tau: 0.065)
                                }
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .contrabass, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: 0.30, pan: 0.0,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                                bassGuitar.pluck(midi: ev.midi, duration: ev.duration, velocity: ev.velocity * 0.80, gain: 0.17, rng: &noiseRNG, sampleRate: sampleRate)
                            } else {
                                bassGuitar.pluck(midi: ev.midi, duration: ev.duration, velocity: ev.velocity, gain: 0.32, rng: &noiseRNG, sampleRate: sampleRate)
                            }
                        case .comp, .figure:
                            electricPiano.trigger(midi: ev.midi, duration: ev.duration, velocity: ev.velocity, gain: 0.25, pan: ev.pan, rng: &noiseRNG, sampleRate: sampleRate)
                        case .melody:
                            if sampleBank.isAvailable {
                                // Smoky CC0 Harmon-mute trumpet floating straight into the midnight hall
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .trumpet, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: ev.level * 1.55, pan: ev.pan,
                                    feltMuffle: false, justSweeten: true, sustainedLayer: true,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            } else {
                                bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                                nextBellSlot = (nextBellSlot + 1) % bells.count
                            }
                        case .glint:
                            if sampleBank.isAvailable {
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .harp, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: ev.level * 1.65, pan: ev.pan,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            }
                        }

                    case .nightDrive, .blackCircuit:
                        // High-momentum PULSE suite movements: tight club kit + rolling bass + Fred again.. piano / Reznor analog
                        let isHouse = (activeMode == .nightDrive)
                        switch ev.kind {
                        case .drum:
                            if let drum = GrooveDrum(rawValue: ev.midi) {
                                let g: Float
                                switch drum {
                                case .kick:       g = isHouse ? 0.44 : 0.42
                                case .snare:      g = isHouse ? 0.22 : 0.26
                                case .ghostSnare: g = 0.18
                                case .rim:        g = isHouse ? 0.20 : 0.26
                                case .shaker:     g = 0.12
                                case .tightHat:   g = isHouse ? 0.17 : 0.16
                                case .openHat:    g = isHouse ? 0.18 : 0.15
                                }
                                drumKit.trigger(drum, velocity: ev.velocity, gain: g * intGrooveScale, pan: ev.pan, bank: sampleBank, clubPunch: true, rng: &noiseRNG, sampleRate: sampleRate)
                            }
                        case .bass:
                            bassGuitar.pluck(midi: ev.midi, duration: ev.duration, velocity: ev.velocity, gain: isHouse ? 0.34 : 0.36, rng: &noiseRNG, sampleRate: sampleRate)
                        case .comp:
                            if sampleBank.isAvailable {
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .piano, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: ev.level * (isHouse ? 1.55 : 1.75), pan: ev.pan,
                                    feltMuffle: !isHouse, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            } else {
                                bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                                nextBellSlot = (nextBellSlot + 1) % bells.count
                            }
                        case .figure:
                            // Warm filtered PolyBLEP analog shimmer (Night Drive) or Reznor dark motor bass (Black Circuit)
                            analogs[nextAnalogSlot].trigger(
                                event: ev,
                                filterHorizon: currentBar.macroFilterHorizon,
                                resonanceBoost: currentBar.macroResonance * (isHouse ? 0.85 : 1.15),
                                isPluck: false,
                                rng: &noiseRNG,
                                sampleRate: sampleRate
                            )
                            nextAnalogSlot = (nextAnalogSlot + 1) % analogs.count
                        case .melody, .glint:
                            if sampleBank.isAvailable {
                                let inst: AcousticInstrumentID = isHouse ? .piano : .harp
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: inst, midi: ev.midi, rootMidi: root,
                                    velocity: ev.velocity, duration: ev.duration,
                                    level: ev.level * (isHouse ? 1.80 : 1.65), pan: ev.pan,
                                    feltMuffle: false, justSweeten: false, sustainedLayer: false,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            } else {
                                bells[nextBellSlot].trigger(event: ev, rng: &noiseRNG, sampleRate: sampleRate)
                                nextBellSlot = (nextBellSlot + 1) % bells.count
                            }
                        }
                    }
                    barBellCursor += 1
                }

                while barSustainCursor < currentBar.sustainCount && currentBar.sustained[barSustainCursor].at <= relTime {
                    let ev = currentBar.sustained[barSustainCursor]
                    if ev.kind == .bass || ev.kind == .strings {
                        visualRing.recordNote(midi: ev.midi, pan: ev.pan, velocity: min(1.0, max(0.35, ev.level * 1.8)), kind: 3, clockSec: clockSec)
                    }
                    if ev.kind == .strings {
                        if sampleBank.isAvailable {
                            // Real CC0 Orchestral & Chamber Strings:
                            // - Violin Section + expressive Solo Violin duet on singing high lines (Kinetic Pulse, Soir d'Été, Gymnopédie)
                            // - Cello Section for warm low lines (< MIDI 64) — zero synthetic wavetable buzz!
                            let susInst: AcousticInstrumentID
                            let strMidi: Int
                            let strScale: Double
                            var addSoloDuet = false
                            if activeMode == .rain && barSustainCursor % 2 == 1 {
                                susInst = .glass
                                strMidi = ev.midi > 74 ? ev.midi - 12 : ev.midi
                                strScale = 1.45
                            } else if ev.midi >= 64 {
                                strMidi = ev.midi > 83 ? ev.midi - 12 : ev.midi
                                if (activeMode == .pulse || activeMode == .soirDete || activeMode == .drift) && strMidi >= 69 {
                                    // Lush Violin Section foundation + singing intimate Solo Violin voice on top
                                    susInst = .violin
                                    strScale = (activeMode == .pulse) ? 1.65 : 1.45
                                    addSoloDuet = true
                                } else {
                                    susInst = .violin
                                    strScale = (activeMode == .pulse) ? 2.10 : 1.90
                                }
                            } else {
                                susInst = .cello
                                strMidi = ev.midi
                                strScale = 2.40
                            }
                            _ = samplerVoices[claimSamplerSlot()].trigger(
                                bank: sampleBank, instrument: susInst, midi: strMidi, rootMidi: currentBar.rootMidi,
                                velocity: 0.70, duration: ev.duration,
                                level: ev.level * strScale, pan: ev.pan,
                                feltMuffle: false, justSweeten: true, sustainedLayer: true,
                                rng: &noiseRNG, sampleRate: sampleRate
                            )
                            if addSoloDuet {
                                _ = samplerVoices[claimSamplerSlot()].trigger(
                                    bank: sampleBank, instrument: .soloViolin, midi: strMidi, rootMidi: currentBar.rootMidi,
                                    velocity: 0.68, duration: ev.duration,
                                    level: ev.level * (activeMode == .pulse ? 1.18 : 0.95), pan: -ev.pan * 0.45,
                                    feltMuffle: false, justSweeten: true, sustainedLayer: true,
                                    rng: &noiseRNG, sampleRate: sampleRate
                                )
                            }
                        } else {
                            // Zero-sample fallback only
                            strings[nextStringSlot].trigger(event: ev, rootMidi: currentBar.rootMidi, rng: &noiseRNG, sampleRate: sampleRate)
                            nextStringSlot = (nextStringSlot + 1) % strings.count
                        }
                    } else {
                        pads[nextPadSlot].trigger(event: ev, rootMidi: currentBar.rootMidi, rng: &noiseRNG)
                        nextPadSlot = (nextPadSlot + 1) % pads.count
                    }
                    barSustainCursor += 1
                }

                if relTime >= currentBar.secondsPerBar {
                    currentBarStartSec += currentBar.secondsPerBar
                    pullNextBar(mode: mode, circadian: circadian, allowSyncFallback: allowSyncFallback)
                }
            }
            clockSec += dt

            // 1. Render Primary Acoustic & Modular Voices
            var figL: Float = 0, figR: Float = 0
            var melL: Float = 0, melR: Float = 0
            var celloL: Float = 0, celloR: Float = 0
            var contrabassMono: Float = 0

            // Stepped in place through a buffer pointer: reading voices through the array getter copied each
            // voice (and retained its sample) every sample, which was most of the render time in busy worlds
            samplerVoices.withUnsafeMutableBufferPointer { vs in
                for sv in 0..<vs.count where vs[sv].active {
                    let (vL, vR) = vs[sv].step(dt: dt)
                    let inst = vs[sv].instrument
                    if inst == .contrabass {
                        // Upright contrabass stays dry and centered in the bass bus (zero tape echo / chorus blur)
                        contrabassMono += 0.5 * (vL + vR)
                    } else if vs[sv].isSustainedLayer {
                        celloL += vL; celloR += vR
                    } else if inst == .vibe || inst == .marimba {
                        figL += vL; figR += vR
                    } else {
                        melL += vL; melR += vR
                    }
                }
            }
            for b in 0..<bells.count where bells[b].active {
                let (sL, sR) = bells[b].step(dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable, noise: &noiseRNG)
                if bells[b].isFigure { figL += sL; figR += sR } else { melL += sL; melR += sR }
            }
            for p in 0..<feltPianos.count where feltPianos[p].active {
                let (sL, sR) = feltPianos[p].step(dt: dt, noise: &noiseRNG)
                melL += sL; melR += sR
            }
            for a in 0..<analogs.count where analogs[a].active {
                let (sL, sR) = analogs[a].step(dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable)
                if analogs[a].isPluck { melL += sL; melR += sR } else { figL += sL; figR += sR }
            }
            for g in 0..<glassBowls.count where glassBowls[g].active {
                let (sL, sR) = glassBowls[g].step(dt: dt, sineTable: bank.sineTable)
                melL += sL; melR += sR
            }

            if activeMode == .groove || activeMode == .velvet || activeMode == .mossGarden || activeMode.isPianoWorld {
                // Classic Fender Suitcase stereo vibrato (slow hypnotic sway on Low Sun, darker 2.4 Hz on Velvet, dreamy 1.8 Hz on Moss Garden)
                let tremHz: Double = activeMode == .mossGarden ? 1.8 : (activeMode == .velvet ? 2.4 : (activeMode == .groove ? 3.6 : 4.4))
                let tremDepth: Float = activeMode == .mossGarden ? 0.20 : (activeMode == .velvet ? 0.28 : (activeMode == .groove ? 0.24 : 0.10))
                let (eL, eR) = electricPiano.step(dt: dt, tremHz: tremHz, tremDepth: tremDepth, rng: &noiseRNG, sampleRate: sampleRate)
                figL += eL; figR += eR
            }

            // Mutable Instruments Rings 56-mode physical resonator -> 3D Binaural Sonic Gyroscope!
            let (ringRawL, ringRawR) = rings.step(dt: dt, noise: &noiseRNG)
            let (ringBinL, ringBinR) = binauralOrbit.process(
                ringRawL, ringRawR,
                orbitHz: activeMode == .pulse ? 0.055 : 0.032,
                maxAzimuthRad: activeMode == .pulse ? 1.20 : 0.85,
                dt: dt, sampleRate: sampleRate
            )
            melL += ringBinL
            melR += ringBinR

            // Gentle warm console saturation on figure bus (open transients, zero fuzz)
            let bias: Float = 0.099668 // tanh(0.10)
            figL = (tanh(1.35 * figL + 0.10) - bias) / 1.35
            figR = (tanh(1.35 * figR + 0.10) - bias) / 1.35

            // Roland RE-201 Tape Space Echo + restrained Stereo Chorus (keeps acoustic piano/harp solid)
            let (feL, feR) = figureTapeEcho.process(
                figL, figR,
                delaySecL: figDelayL, delaySecR: figDelayR,
                send: figEchoSend, feedback: 0.34,
                toneHz: tapeToneHz, wowDepthMs: tapeWowMs * 0.80,
                dt: dt, sampleRate: sampleRate
            )
            let (fcL, fcR) = figureChorus.process(feL, feR, dt: dt, sampleRate: sampleRate, depthSec: 0.0013, amount: 0.12)

            let (meL, meR) = melodyTapeEcho.process(
                melL, melR,
                delaySecL: melDelayL, delaySecR: melDelayR,
                send: melEchoSend, feedback: 0.32,
                toneHz: tapeToneHz * 0.92, wowDepthMs: tapeWowMs * 0.85,
                dt: dt, sampleRate: sampleRate
            )
            let (mcL, mcR) = melodyChorus.process(meL, meR, dt: dt, sampleRate: sampleRate, depthSec: 0.0009, amount: 0.07)

            // Mutable Instruments Beads Live Granular Cloud (zero +12st octave-up shimmer pings; pure warm tape halo)
            let cloudInL = melL + figL * 0.65
            let cloudInR = melR + figR * 0.65
            let cloudDens: Double = (activeMode == .drift || activeMode == .still) ? 5.2 : (activeMode == .rain ? 6.2 : 5.6)
            let cloudShim: Double = 0.0
            let cloudRev: Double  = (activeMode == .drift || activeMode == .still) ? 0.45 : (activeMode == .focus || activeMode == .soirDete ? 0.32 : 0.26)
            let isSatieWorld = activeMode.isPianoWorld
            let cloudSub: Double  = isSatieWorld ? 0.0 : ((activeMode == .pulse) ? 0.34 : ((activeMode == .drift || activeMode == .still) ? 0.28 : 0.18))
            let baseCloudWet: Float = (activeMode == .drift || activeMode == .still) ? 0.30 : (activeMode == .rain ? 0.28 : (activeMode == .pulse ? 0.15 : 0.20))
            // The Satie worlds keep the granular cloud faint: the piano should sound like a piano
            let cloudWet: Float = baseCloudWet * intCloudScale * (isSatieWorld ? 0.45 : 1.0)
            let (beadsL, beadsR) = beads.process(
                cloudInL, cloudInR,
                densityHz: cloudDens,
                shimmerProb: cloudShim,
                reverseProb: cloudRev,
                subProb: cloudSub,
                sampleRate: sampleRate
            )

            // 2. Render Real CC0 Bowed Cello Section + Ensemble Strings (ZDF band cleaning)
            var sL: Float = celloL, sR: Float = celloR
            for st in 0..<strings.count where strings[st].active {
                let (vL, vR) = strings[st].step(dt: dt, bank: bank, noise: &noiseRNG)
                sL += vL; sR += vR
            }
            let strCleanL = strHpL.highpass(strLpL.lowpass(sL))
            let strCleanR = strHpR.highpass(strLpR.lowpass(sR))
            let (scL, scR) = stringChorus.process(strCleanL, strCleanR, dt: dt, sampleRate: sampleRate, depthSec: 0.0026, amount: 0.20)

            // 3. Render Just-Intonation Wide Pad + Acoustic Bass
            var pL: Float = 0, pR: Float = 0
            var bsL: Float = contrabassMono, bsR: Float = contrabassMono
            for k in 0..<pads.count where pads[k].active {
                let (vL, vR) = pads[k].step(dt: dt, bank: bank)
                if pads[k].isBass { bsL += vL; bsR += vR } else { pL += vL; pR += vR }
            }
            var filtPadL = padLpL.lowpass(pL)
            var filtPadR = padLpR.lowpass(pR)

            // 4. Mode-specific Groove (Kinetic Pulse) + Beat-Locked 14.40 Hz Beta Shimmer (Woods & Loui 2024)
            //    Strictly applied ONLY to background pad/cloud/wet halo (never chopping dry foreground instruments)
            //    with gentle stereo phase soften so ears hear velvety flow with zero helicopter flutter.
            var pulseSub: Float = 0
            var percL: Float = 0, percR: Float = 0
            var sidechainGain: Float = 1.0
            var betaPadGainL: Float = 1.0
            var betaPadGainR: Float = 1.0
            var betaSheenL: Float = 1.0
            var betaSheenR: Float = 1.0
            if activeMode == .pulse {
                let grv = grooveEngine.step(
                    clockSec: clockSec, spb: spb, dt: dt, sampleRate: sampleRate,
                    sineTable: bank.sineTable, noise: &noiseRNG
                )
                pulseSub = grv.sub * intGrooveScale
                percL = grv.percL * intGrooveScale
                percR = grv.percR * intGrooveScale
                sidechainGain = 1.0 - (1.0 - grv.sidechainGain) * intGrooveScale
                // Pad gently breathes around the felt studio kick
                filtPadL *= sidechainGain
                filtPadR *= sidechainGain

                // 108 BPM = 1.80 beats/s -> 14.40 Hz = exact 8:1 32nd-note lock inside 14-16 Hz beta band!
                // Ultra-gentle modulation (+/-0.35 dB sheen, +/-0.75 dB pad/wet) with 36° stereo soften -> silky in headphones
                betaAmPhase += 14.40 * dt
                if betaAmPhase >= 1.0 { betaAmPhase -= floor(betaAmPhase) }
                // New: the 14.4 Hz pad tremolo fades to 40% between minutes 20 and 30
                let padDepth: Float = (intensity == .still ? 0.14 : (intensity == .deep ? 0.22 : 0.18))
                let sheenDepth: Float = (intensity == .still ? 0.05 : (intensity == .deep ? 0.11 : 0.08))
                let waveL = 0.5 - 0.5 * Float(cos(2.0 * Double.pi * betaAmPhase))
                let waveR = 0.5 - 0.5 * Float(cos(2.0 * Double.pi * (betaAmPhase + 0.10)))
                let padNorm = 1.0 / (1.0 - padDepth * 0.5)
                let sheenNorm = 1.0 / (1.0 - sheenDepth * 0.5)
                betaPadGainL = (1.0 - padDepth * waveL) * padNorm
                betaPadGainR = (1.0 - padDepth * waveR) * padNorm
                betaSheenL = (1.0 - sheenDepth * waveL) * sheenNorm
                betaSheenR = (1.0 - sheenDepth * waveR) * sheenNorm
            }

            if activeMode == .groove || activeMode == .velvet || activeMode == .nightDrive || activeMode == .blackCircuit {
                let kit = drumKit.step(dt: dt, rng: &noiseRNG)
                let bass = bassGuitar.step(rng: &noiseRNG, sampleRate: sampleRate)
                // Kick and bass stay mono and dry; tops are softened above ~6.2 kHz
                pulseSub = kit.kick + bass * ((activeMode == .nightDrive || activeMode == .blackCircuit) ? 0.78 : 0.70)
                percL = drumTopLpL.lowpass(kit.topL)
                percR = drumTopLpR.lowpass(kit.topR)
                // Silky kick-driven sidechain pump (~2 dB on Low Sun/Velvet, ~4.5–5.5 dB euphoric pump on Night Drive / Black Circuit!)
                let pumpDepth: Float = (activeMode == .nightDrive) ? 0.48 : (activeMode == .blackCircuit ? 0.36 : 0.21)
                let pumpSens: Float  = (activeMode == .nightDrive || activeMode == .blackCircuit) ? 3.8 : 3.2
                sidechainGain = 1.0 - pumpDepth * min(1.0, drumKit.kickEnv * pumpSens) * intGrooveScale
                filtPadL *= sidechainGain
                filtPadR *= sidechainGain
            }

            // Independent Acoustic Masking Bed:
            // - Rain & Glass and the Rain masking bed now use asynchronous multi-grain StochasticRainField
            //   (zero 18.5s loop seams, -9.5 dB 3.1 kHz ear-canal scoop)
            var rainTexL: Float = 0, rainTexR: Float = 0
            let wantRainBed = (activeMode == .rain && maskingBed != .brown) || (maskingBed == .rain)
            let wantBrownBed = (maskingBed == .brown) || (activeMode == .still && maskingBed == .off)
            if wantRainBed {
                // Keep Rain & Glass rain genuinely audible & steady even in default mode
                let rainGain: Float = (activeMode == .rain) ? 1.95 : 0.78
                if studioRain.isAvailable {
                    let (rL, rR) = courtyardRain.step(
                        elapsedSec: clockSec,
                        // Narrower swells so the rain stays a steady cozy bed
                        depth01: 0.26 + 0.14 * spaceBloom,
                        return01: 0.0,
                        breath01: 0.5 + 0.15 * sin(clockSec * 0.11),
                        dt: dt,
                        sampleRate: sampleRate,
                        sineTable: bank.sineTable
                    )
                    rainTexL += rL * 0.34 * rainGain
                    rainTexR += rR * 0.34 * rainGain
                } else {
                    let (rL, rR) = rainEngine.step(clockSec: clockSec, dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable)
                    rainTexL += rL * 0.30 * rainGain
                    rainTexR += rR * 0.30 * rainGain
                }
            }
            if wantBrownBed {
                let brownScale: Float = (maskingBed == .brown) ? 1.0 : 0.42 // subtle cozy cocoon on Still by default
                let (bL, bR) = velvetBrown.step(clockSec: clockSec, brightnessScale: intBrightScale * arcBrightness, sampleRate: sampleRate)
                rainTexL += bL * brownScale
                rainTexR += bR * brownScale
            }

            // 5. Studio Acoustic Space (32-tap Velvet-Noise ER + Colorless Orthogonal FDN)
            let dryL = ((fcL + mcL) * betaSheenL + (scL * sidechainGain + filtPadL) * betaPadGainL + bsL + pulseSub + percL + rainTexL) * dryTransitionGain + beadsL * cloudWet * sidechainGain * betaPadGainL
            let dryR = ((fcR + mcR) * betaSheenR + (scR * sidechainGain + filtPadR) * betaPadGainR + bsR + pulseSub + percR + rainTexR) * dryTransitionGain + beadsR * cloudWet * sidechainGain * betaPadGainR

            // Keep sub-bass & close rain sheet mostly out of the reverb tank for crystalline clarity
            let revInL = ((fcL + mcL) * betaSheenL + (strCleanL * 0.95 + filtPadL * 0.65) * betaPadGainL + percL * 0.36 + rainTexL * 0.18) * dryTransitionGain + beadsL * (cloudWet * 0.65) * betaPadGainL
            let revInR = ((fcR + mcR) * betaSheenR + (strCleanR * 0.95 + filtPadR * 0.65) * betaPadGainR + percR * 0.36 + rainTexR * 0.18) * dryTransitionGain + beadsR * (cloudWet * 0.65) * betaPadGainR
            let (wetL, wetR) = space.process(
                revInL, revInR,
                preDelayMs: preDelayMs,
                decay: roomDecay,
                dampLP: roomDampLP,
                dampHP: 0.022,
                erMix: erMix,
                modScale: 0.90 + 0.30 * spaceBloom,
                dt: dt,
                sampleRate: sampleRate
            )

            var mixL = dryL + wetL * roomWet * sidechainGain * (activeMode == .pulse ? betaPadGainL : 1.0)
            var mixR = dryR + wetR * roomWet * sidechainGain * (activeMode == .pulse ? betaPadGainR : 1.0)
            if activeMode == .groove || activeMode == .velvet || activeMode == .nightDrive || activeMode == .blackCircuit {
                // Balanced groove EQ: gentle +3.5 dB Rhodes/kit clarity above 1.4 kHz and -2.5 dB de-mud at 260 Hz
                if groovePresenceRate != sampleRate {
                    groovePresenceRate = sampleRate
                    groovePresenceL = .shelf(1400, gainDB: 3.5, high: true, sampleRate: sampleRate)
                    groovePresenceR = .shelf(1400, gainDB: 3.5, high: true, sampleRate: sampleRate)
                    grooveMudL = .peaking(260, gainDB: -2.5, q: 0.9, sampleRate: sampleRate)
                    grooveMudR = .peaking(260, gainDB: -2.5, q: 0.9, sampleRate: sampleRate)
                }
                mixL = grooveMudL.process(groovePresenceL.process(mixL))
                mixR = grooveMudR.process(groovePresenceR.process(mixR))
            }
            if isSatieWorld {
                // The upright piano samples were recorded very softly and sound dark; lift the presence so
                // Satie's melody sings (+6 dB above ~1.8 kHz) and gently de-mud low-mids on Loops
                if satiePresenceRate != sampleRate {
                    satiePresenceRate = sampleRate
                    satiePresenceL = .shelf(1800, gainDB: 6.0, high: true, sampleRate: sampleRate)
                    satiePresenceR = .shelf(1800, gainDB: 6.0, high: true, sampleRate: sampleRate)
                }
                if chamberEqRate != sampleRate {
                    chamberEqRate = sampleRate
                    chamberMudL = .peaking(240, gainDB: -2.2, q: 0.85, sampleRate: sampleRate)
                    chamberMudR = .peaking(240, gainDB: -2.2, q: 0.85, sampleRate: sampleRate)
                    chamberPresenceL = .shelf(2200, gainDB: 2.8, high: true, sampleRate: sampleRate)
                    chamberPresenceR = .shelf(2200, gainDB: 2.8, high: true, sampleRate: sampleRate)
                }
                mixL = satiePresenceL.process(activeMode == .loops ? chamberMudL.process(mixL) : mixL)
                mixR = satiePresenceR.process(activeMode == .loops ? chamberMudR.process(mixR) : mixR)
            } else if activeMode == .focus || activeMode == .lateLight || activeMode == .creek || activeMode == .mossGarden || activeMode == .soirDete || activeMode == .drift || activeMode == .rain || activeMode == .still {
                // Studio chamber clarity: gentle -2.2 dB de-mud dip at 240 Hz + silky +2.8 dB air lift above 2.2 kHz
                if chamberEqRate != sampleRate {
                    chamberEqRate = sampleRate
                    chamberMudL = .peaking(240, gainDB: -2.2, q: 0.85, sampleRate: sampleRate)
                    chamberMudR = .peaking(240, gainDB: -2.2, q: 0.85, sampleRate: sampleRate)
                    chamberPresenceL = .shelf(2200, gainDB: 2.8, high: true, sampleRate: sampleRate)
                    chamberPresenceR = .shelf(2200, gainDB: 2.8, high: true, sampleRate: sampleRate)
                }
                mixL = chamberPresenceL.process(chamberMudL.process(mixL))
                mixR = chamberPresenceR.process(chamberMudR.process(mixR))
            }

            // 6. Audiophile Master Bus (24dB/oct Elliptical Sub-Monoizer + M/S Air + Tube Polish + RMS Optical Glue + Lookahead Limiter)
            // Mode-matched gain calibration (~ -18.5 to -16.0 dBFS RMS across all 4 modes at 75% volume)
            let modeMakeup: Float
            switch activeMode {
            case .focus: modeMakeup = 2.80
            case .creek: modeMakeup = 2.25
            case .mossGarden: modeMakeup = 3.25
            case .lateLight: modeMakeup = 2.80
            case .soirDete: modeMakeup = 5.85
            case .pulse: modeMakeup = 4.55
            case .nightDrive: modeMakeup = 2.45
            case .blackCircuit: modeMakeup = 2.65
            case .rain:  modeMakeup = 6.45
            case .drift: modeMakeup = 7.35
            case .groove: modeMakeup = 1.98
            case .velvet: modeMakeup = 2.65
            case .loops: modeMakeup = 5.55
            case .furniture, .gymnopedies, .gnossiennes, .sarabandes: modeMakeup = 3.8
            case .debussy: modeMakeup = 3.27
            case .faure: modeMakeup = 3.53
            case .scriabin: modeMakeup = 3.13
            case .still: modeMakeup = 9.80
            case .dive:  modeMakeup = 6.3
            }
            var (finalL, finalR) = masterBus.process(
                mixL, mixR,
                airCeilingHz: airCeilingHz,
                stereoWidthBoost: (activeMode == .drift || activeMode == .still) ? 0.15 : ((activeMode == .pulse || activeMode == .nightDrive || activeMode == .blackCircuit || activeMode == .groove || activeMode == .velvet) ? 0.24 : 0.11),
                outputGain: modeMakeup * masterEnv * smoothVol * arcGainScale,
                sampleRate: sampleRate
            )

            if chimeVoiceA.active || chimeVoiceB.active {
                let (cAL, cAR) = chimeVoiceA.step(dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable, noise: &noiseRNG)
                let (cBL, cBR) = chimeVoiceB.step(dt: dt, sampleRate: sampleRate, sineTable: bank.sineTable, noise: &noiseRNG)
                finalL = tanh((finalL + (cAL + cBL) * 1.25) / 0.94) * 0.94
                finalR = tanh((finalR + (cAR + cBR) * 1.25) / 0.94) * 0.94
            }

            outL[i] = finalL
            outR[i] = finalR
            blockPeak = max(blockPeak, abs(finalL), abs(finalR))
        }

        if hasCurrentBar {
            let rel = max(0.0, min(1.0, (clockSec - currentBarStartSec) / max(0.01, currentBar.secondsPerBar)))
            let packed: UInt64 = UInt64(currentBar.barInForm & 0x3F)
                | (UInt64(min(1023, currentBar.pass)) << 6)
                | (UInt64(currentBar.chordIndex & 0x3F) << 16)
                | (UInt64(currentBar.didSwapFigure ? 1 : 0) << 22)
                | (UInt64(Int(rel * 255.0) & 0xFF) << 24)
            telemetryPackedAtom.store(packed, ordering: .releasing)
        }

        visualRing.updateClock(clockSec: clockSec)
        visualRing.updateMeditation(
            breath01: lastMedBreath,
            depth01: lastMedDepth,
            deltaHz: lastMedDeltaHz,
            isDeepDive: isDeepMeditation
        )
        isAudibleOutput = blockPeak > 0.0008
    }
}

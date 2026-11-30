import AcousticCore
import AppKit
import SwiftUI

// Satie Lab: a curated developer listening room. Play any world on the real engine,
// audition newly upgraded movements first, step through multi-movement suites, and log notes.

@main
struct SatieLabApp: App {
    @StateObject private var lab = LabModel()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        DispatchQueue.main.async { NSApplication.shared.activate(ignoringOtherApps: true) }
    }

    var body: some Scene {
        WindowGroup("Satie Lab · Listening Room") {
            LabView()
                .environmentObject(lab)
                .frame(minWidth: 900, minHeight: 620)
        }
        .windowResizability(.contentMinSize)
    }
}

// MARK: - Model

struct LabNote: Codable, Identifiable {
    var id = UUID()
    var time: Date
    var build: String
    var world: String
    /// The channel the movement was heard in, when `world` is one movement of a suite
    var channel: String?
    var worldTitle: String
    var bar: Int
    var markedBar: Int?
    var section: String
    var chord: String
    var listenedSeconds: Int
    var timeOfDay: String
    var version: String?
    var rating: Int?
    var tags: [String]
    var note: String
}

struct LabRowItem: Identifiable {
    let mode: FocusSoundscape
    let badge: String?
    let caption: String
    var id: String { "\(mode.rawValue)-\(badge ?? "")" }
}

@MainActor
final class LabModel: ObservableObject {
    let engine: FocusSoundEngine
    private let ring = StereoRingBuffer()

    @Published var world: FocusSoundscape = .soirDete
    @Published var currentMovement: FocusSoundscape = .soirDete
    @Published var playing = false
    @Published var timeOfDay: CircadianPhase = .afternoon { didSet { engine.setCircadianPhase(timeOfDay) } }
    @Published var telemetry = ScoreTelemetry.empty
    @Published var pieceTitle = ""
    @Published var levelDB: Float = -80
    @Published var listened: TimeInterval = 0
    @Published var notes: [LabNote] = []
    @Published var draft = ""
    @Published var draftTags: Set<String> = []
    @Published var draftRating: Int?
    @Published var markedBar: Int?
    @Published var showBenchmarks = false

    static let featuredNew: [LabRowItem] = [
        LabRowItem(mode: .creek,        badge: "NEW",      caption: "Yoshimura GREEN · rosewood marimba, vibe & flute"),
        LabRowItem(mode: .mossGarden,   badge: "NEW",      caption: "Yoshimura GREEN · glassy bell chords & felt piano"),
        LabRowItem(mode: .soirDete,     badge: "NEW",      caption: "Piano, harp, solo flute, clarinet & violins"),
        LabRowItem(mode: .velvet,       badge: "NEW",      caption: "Renee's pick · 68 BPM 12/8 + Harmon-mute horn"),
        LabRowItem(mode: .nightDrive,   badge: "NEW",      caption: "122 BPM · RÜFÜS × Fred again.. piano house"),
        LabRowItem(mode: .blackCircuit, badge: "NEW",      caption: "126 BPM · Reznor × Joy Orbison dark 2-step"),
        LabRowItem(mode: .groove,       badge: "UPGRADED", caption: "Low Sun · real CC0 drums & upright contrabass"),
        LabRowItem(mode: .pulse,        badge: "UPGRADED", caption: "Kinetic Pulse · real violins (no synthetic high note)"),
    ]

    static let suites: [LabRowItem] = [
        LabRowItem(mode: .focus,  badge: "6-PART", caption: "Soft Light → Creek → Late Light → Moss → Soir → Loops (~2.5m ea)"),
        LabRowItem(mode: .pulse,  badge: "3-PART", caption: "Kinetic Pulse → Night Drive → Black Circuit (~2.5m ea)"),
        LabRowItem(mode: .groove, badge: "2-PART", caption: "Low Sun → After Hours (day: Low Sun · night: After Hours)"),
        LabRowItem(mode: .rain,   badge: "2-MODE", caption: "Rain & Glass · Still (holds chosen atmosphere steadily)"),
        LabRowItem(mode: .drift,  badge: "5-PART", caption: "Gymnopédie → Debussy → Fauré → Gnossiennes → Préludes"),
    ]

    static let otherShipping: [LabRowItem] = [
        LabRowItem(mode: .still, badge: nil, caption: "Zero-melody deep reading cocoon (inside RAIN)"),
        LabRowItem(mode: .dive,  badge: nil, caption: "Breath pacer + post-matrix binaural meditation"),
    ]

    static let archiveBenchmarks: [FocusSoundscape] = [
        .lateLight, .loops, .furniture, .gymnopedies, .gnossiennes, .sarabandes, .debussy, .faure, .scriabin,
    ]

    static let tagChoices = [
        "Love it", "Would keep this on", "Good for deep work", "Groove feels good",
        "Groove feels off", "Too busy", "Too sparse", "Repetitive", "Boring", "Distracting",
        "Too dark", "Too bright", "Muddy", "Harsh", "Too loud", "Too quiet",
    ]

    let feedbackURL: URL
    let build: String
    private var timer: Timer?
    private var lastTick = Date()

    init() {
        engine = FocusSoundEngine(ringBuffer: ring)
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        feedbackURL = root.appendingPathComponent("Lab/feedback.jsonl")
        build = Bundle.main.object(forInfoDictionaryKey: "SatieLabBuild") as? String ?? "dev"
        try? FileManager.default.createDirectory(at: feedbackURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        loadNotes()
        engine.setVolume(0.75)
        engine.setMode(.soirDete)
        timeOfDay = CircadianPhase.current()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let now = Date()
        if engine.isPlaying { listened += now.timeIntervalSince(lastTick) }
        lastTick = now
        telemetry = engine.scoreTelemetry
        pieceTitle = engine.currentPieceTitle
        currentMovement = engine.isPlaying ? engine.currentMovement : world
        playing = engine.isPlaying
        let rms = ring.recentRMS(frameCount: 9600)
        levelDB = rms > 0 ? 20 * log10(rms) : -80
    }

    var bar: Int { telemetry.pass * 32 + telemetry.barInForm }

    var activeTitle: String {
        if world.isSuite && playing {
            let list = world.suiteMovements
            let idx = (list.firstIndex(of: currentMovement) ?? 0) + 1
            return "\(currentMovement.title)  (\(world.shortLabel) \(idx)/\(list.count))"
        }
        return world.title
    }

    var sectionLabel: String {
        if !pieceTitle.isEmpty { return pieceTitle }
        let m = heardWorld
        switch m {
        case .creek:
            switch telemetry.barInForm / 8 {
            case 0: return "A · Sunlit Creek (marimba & vibraphone)"
            case 1: return "A' · Water Ripples (harp & solo flute)"
            case 2: return "B · Lydian Bloom (full sunlit canopy)"
            default: return "A'' · Creek Settle"
            }
        case .mossGarden:
            switch telemetry.barInForm / 8 {
            case 0: return "A · Morning Mist (glassy bells & piano)"
            case 1: return "A' · Moss & Reed (clarinet horizon)"
            case 2: return "B · Green Stillness (wine glass & swells)"
            default: return "A'' · Quiet Rest"
            }
        case .soirDete:
            switch telemetry.barInForm / 8 {
            case 0: return "A · Crépuscule (rolled chords & clarinet)"
            case 1: return "A' · Reflets dans l'eau (water ripples)"
            case 2: return "B · Jardin Féerique (harp sweeps & solo flute)"
            default: return "A'' · Nuit d'Été (dusk settle)"
            }
        case .velvet:
            if bar < 2 { return "Intro · Rhodes only" }
            if bar < 4 { return "Intro · cross-stick & bass" }
            return telemetry.barInForm / 8 == 0 ? "Smoky cross-stick pocket" : "Full 12/8 midnight groove"
        case .nightDrive:
            return bar < 6 ? "Intro ramp" : (telemetry.barInForm / 8 == 2 ? "Euphoric peak + strings" : "4-on-the-floor piano house")
        case .blackCircuit:
            return bar < 4 ? "Intro pulse" : "Dark 2-step + Reznor motor bass"
        case .groove:
            if bar < 4 { return "Intro · keys & bass" }
            if bar < 8 { return "Intro · cross-stick kit" }
            return (telemetry.pass % 4 == 0) ? "Light cross-stick pocket" : "Full studio drum kit"
        default:
            return "Pass \(telemetry.pass + 1), section \(telemetry.barInForm / 8 + 1) of 4"
        }
    }

    var listeningGuide: String {
        let m = heardWorld
        switch m {
        case .soirDete:
            return "Listen for the rolled felt-piano opening, warm bass on every chord change, chalumeau clarinet in A', and the B-section climax (bar 17) where sweeping concert harp, violins, and Debussy solo flute answer the piano."
        case .creek:
            return "FOCUS Suite 2/6 — Hiroshi Yoshimura 'GREEN' inspired (84 BPM, G major / C Lydian): bubbling CC0 rosewood marimba water-drop ostinato, soft vibraphone chord petals, concert harp sunlight droplets, and whisper-soft solo flute breeze."
        case .mossGarden:
            return "FOCUS Suite 4/6 — Hiroshi Yoshimura 'GREEN' inspired (66 BPM, D major / G Lydian): slow-breathing glassy electric-bell chord swells, delicate velvet felt-piano replies, bowed crystal wine glasses, and warm chalumeau clarinet."
        case .velvet:
            return "Renee's midnight slow-burn (68 BPM 12/8 in F minor): heavy-lidded wooden cross-stick dragging behind the beat, upright contrabass pizzicato, syrupy Suitcase Rhodes, dark strings, and smoky CC0 Harmon-mute trumpet."
        case .nightDrive:
            return "PULSE Suite 2/3 (122 BPM A minor — RÜFÜS DU SOL × Fred again..): tight 4-on-the-floor club kick, ~5 dB sidechain pump on the lush pad & hall, syncopated dual-velocity upright piano stabs, rolling 16th bass, and rising strings."
        case .blackCircuit:
            return "PULSE Suite 3/3 (126 BPM F# minor — Trent Reznor × Joy Orbison): skippy 56%-swung UK 2-step kick/rim pocket, dark 8th-note pulsing analog bass, tense 3-against-4 felt-piano ostinato, and shadowy low cello."
        case .groove:
            return "Low Sun rebuilt with real round-robin CC0 acoustic drums (muted wool kick, vintage snare, ghost taps, cross-stick, closed/open hats, cabasa) and real upright contrabass pizzicato beneath the Suitcase Rhodes & vibraphone."
        case .pulse:
            return "Kinetic Pulse (PULSE Suite 1/3): synthetic high note replaced by a real Violin Section + Solo Violin duet and warm concert harp/vibe. Click 'Next movement ›' to glide cleanly into Night Drive → Black Circuit."
        case .focus:
            return "Soft Light (FOCUS Suite 1/6, ~2.5 min per movement): dual-velocity pp/mf upright piano. Glides automatically via 1-bar common-tone Ma bridges: Soft Light → Creek → Late Light → Moss Garden → Soir d'Été → Loops."
        case .drift:
            return "Gymnopédie (NIGHT Suite 1/5, ~2.5 min per movement): felt upright + cello & solo violin. Click 'Next movement ›' to glide through Clair de Lune → Pavane → Gnossiennes → Préludes."
        case .rain:
            return "Audible non-repeating Kyoto rain field (zero 18.5s loop seam) cradling soft vibraphone, harp, and friction wine glasses."
        case .still:
            return "Zero-melody suspended study cocoon with subtle velvet brown noise."
        case .dive:
            return "Guided 8.5 → 5.5 bpm breath pacer with post-matrix binaural beats and stochastic rain."
        case .lateLight:
            return "FOCUS Suite 3/6: F major at 68 BPM with descending Bbmaj9–Am7–Gm9–Fmaj7 line and dual-velocity pp/mf piano."
        case .loops:
            return "FOCUS Suite 6/6: Six piano phrases on unequal prime loops, warmer with dual-velocity pp/mf upright piano."
        default:
            return "Repertoire benchmark / Lab study piece."
        }
    }

    /// The movement being heard: the world itself, or the current movement of a suite channel.
    var heardWorld: FocusSoundscape { world.isSuite && playing ? currentMovement : world }

    var jumps: [(String, Int)] {
        let world = heardWorld
        if SatieRepertoire.collection(for: world) != nil {
            return SatieRepertoire.pieceStarts(for: world).map { ($0.0, max(1, $0.1)) }
        }
        switch world {
        case .creek:
            return [("Sunlit Marimba", 0), ("Flute Breeze", 8), ("Lydian Bloom", 16), ("Settle", 24), ("Pass 2", 32)]
        case .mossGarden:
            return [("Glassy Bells", 0), ("Clarinet Horizon", 8), ("Green Stillness", 16), ("Quiet Rest", 24), ("Pass 2", 32)]
        case .soirDete:
            return [("Crépuscule", 0), ("Water + Clarinet", 8), ("Harp + Flute Climax", 16), ("Dusk Settle", 24), ("Pass 2", 32)]
        case .velvet:
            return [("Intro", 0), ("Smoky Horn", 4), ("Full 12/8 Groove", 12), ("Middle Swell", 16), ("Pass 2", 32)]
        case .nightDrive:
            return [("Intro", 0), ("House Drop", 6), ("Full + Strings", 16), ("Peak Lift", 20), ("Pass 2", 32)]
        case .blackCircuit:
            return [("Intro", 0), ("2-Step Drop", 4), ("Reznor Motor", 12), ("Dark Climax", 16), ("Pass 2", 32)]
        case .groove:
            return [("Start", 0), ("Light Kit", 8), ("Full Studio Kit", 36), ("Pass 2", 64)]
        default:
            return [("Start", 0), ("Middle", 16), ("Second pass", 32), ("Third pass", 64)]
        }
    }

    func toggle() {
        if engine.isPlaying {
            engine.stop()
        } else {
            engine.start(mode: world)
            engine.setCircadianPhase(timeOfDay)
        }
        playing = engine.isPlaying
    }

    func select(_ mode: FocusSoundscape, autoPlay: Bool = true) {
        let changed = (mode != world)
        world = mode
        currentMovement = mode
        if changed {
            listened = 0
            markedBar = nil
            engine.setMode(mode)
        }
        if autoPlay && !engine.isPlaying {
            engine.start(mode: mode)
            engine.setCircadianPhase(timeOfDay)
            playing = engine.isPlaying
        }
    }

    func jump(to target: Int) {
        if !engine.isPlaying { toggle() }
        engine.jumpToBar(target)
    }

    func nextMovement() {
        if !engine.isPlaying {
            engine.start(mode: world)
            engine.setCircadianPhase(timeOfDay)
        }
        engine.advanceMovement()
        currentMovement = engine.currentMovement
    }

    func mark() { markedBar = bar }

    func saveNote() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty || !draftTags.isEmpty || draftRating != nil else { return }
        let note = LabNote(
            time: Date(), build: build, world: heardWorld.rawValue,
            channel: heardWorld == world ? nil : world.rawValue, worldTitle: activeTitle,
            bar: bar, markedBar: markedBar, section: sectionLabel, chord: pieceTitle.isEmpty ? telemetry.chordLabel : pieceTitle,
            listenedSeconds: Int(listened), timeOfDay: timeOfDay.label, version: build,
            rating: draftRating, tags: draftTags.sorted(), note: text
        )
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        if let data = try? enc.encode(note), let line = String(data: data, encoding: .utf8).map({ $0 + "\n" }) {
            if let h = try? FileHandle(forWritingTo: feedbackURL) {
                h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close()
            } else {
                try? Data(line.utf8).write(to: feedbackURL)
            }
        }
        notes.insert(note, at: 0)
        draft = ""; draftTags = []; draftRating = nil; markedBar = nil
    }

    private func loadNotes() {
        guard let text = try? String(contentsOf: feedbackURL, encoding: .utf8) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        notes = text.split(separator: "\n").compactMap { try? dec.decode(LabNote.self, from: Data($0.utf8)) }.reversed()
    }

    func lastRating(for mode: FocusSoundscape) -> Int? {
        notes.first { $0.world == mode.rawValue && $0.rating != nil }?.rating
    }
}

// MARK: - Views

struct LabView: View {
    @EnvironmentObject var lab: LabModel

    var body: some View {
        HStack(spacing: 0) {
            worldColumn.frame(width: 278)
            Divider()
            VStack(spacing: 0) {
                nowPlaying
                Divider()
                feedback
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var worldColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Listening Queue").font(.headline)
                Spacer()
                Text("\(FocusSoundEngine.loadedAcousticSampleCount) samples")
                    .font(.caption2).foregroundStyle(.secondary).monospacedDigit()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    sectionHeader("LISTEN FIRST · NEW & UPGRADED")
                    ForEach(LabModel.featuredNew) { item in
                        rowButton(item)
                    }

                    sectionHeader("MULTI-MOVEMENT SUITES")
                        .padding(.top, 10)
                    ForEach(LabModel.suites) { item in
                        rowButton(item)
                    }

                    sectionHeader("OTHER SHIPPING")
                        .padding(.top, 10)
                    ForEach(LabModel.otherShipping) { item in
                        rowButton(item)
                    }

                    DisclosureGroup("Benchmarks & Archive (\(LabModel.archiveBenchmarks.count))", isExpanded: $lab.showBenchmarks) {
                        VStack(alignment: .leading, spacing: 3) {
                            ForEach(LabModel.archiveBenchmarks) { mode in
                                rowButton(LabRowItem(mode: mode, badge: nil, caption: mode.subtitle))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.top, 10)
                }
            }
            Divider()
            Picker("Time", selection: $lab.timeOfDay) {
                ForEach([CircadianPhase.morning, .afternoon, .night], id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(14)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.bottom, 2)
    }

    private func rowButton(_ item: LabRowItem) -> some View {
        let selected = (lab.world == item.mode)
        return Button { lab.select(item.mode, autoPlay: true) } label: {
            HStack(alignment: .top, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(item.mode.title)
                            .fontWeight(selected ? .semibold : .regular)
                            .lineLimit(1)
                        if let badge = item.badge {
                            Text(badge)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5).padding(.vertical, 1.5)
                                .background(Capsule().fill(badge == "NEW" ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.18)))
                                .foregroundStyle(badge == "NEW" ? Color.accentColor : Color.secondary)
                        }
                    }
                    Text(item.caption)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                if let r = lab.lastRating(for: item.mode) {
                    Text("\(r)/5").font(.caption2).foregroundStyle(.secondary).monospacedDigit()
                }
            }
            .padding(.vertical, 6).padding(.horizontal, 8)
            .background(RoundedRectangle(cornerRadius: 7).fill(selected ? Color.accentColor.opacity(0.16) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var nowPlaying: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 16) {
                Button { lab.toggle() } label: {
                    Image(systemName: lab.playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 22))
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(Color.accentColor.opacity(0.2)))
                }
                .buttonStyle(.plain)
                .keyboardShortcut("p", modifiers: .command)
                .help("Play or pause (⌘P)")

                VStack(alignment: .leading, spacing: 3) {
                    Text(lab.activeTitle).font(.title2).fontWeight(.semibold)
                    Text(lab.pieceTitle.isEmpty ? "\(lab.sectionLabel) · bar \(lab.bar + 1) · \(lab.telemetry.chordLabel)" : "\(lab.pieceTitle) · bar \(lab.bar + 1)")
                        .foregroundStyle(.secondary)
                    Text("Listened \(Self.clock(lab.listened))").font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    if lab.world.isSuite {
                        Button("Next movement ›") { lab.nextMovement() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    }
                    meter
                }
            }

            Text(lab.listeningGuide)
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.08)))

            HStack(spacing: 6) {
                Text("Jump to").font(.caption).foregroundStyle(.secondary)
                ForEach(lab.jumps, id: \.1) { item in
                    Button(item.0) { lab.jump(to: item.1) }
                        .controlSize(.small)
                }
            }
        }
        .padding(16)
    }

    private static func clock(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    private var meter: some View {
        let norm = CGFloat(max(0, min(1, (lab.levelDB + 40) / 40)))
        return ZStack(alignment: .leading) {
            Capsule().fill(Color.secondary.opacity(0.2))
            Capsule().fill(Color.green.opacity(0.8)).frame(width: 96 * norm)
        }
        .frame(width: 96, height: 6)
        .help(String(format: "%.0f dBFS RMS", lab.levelDB))
    }

    private var feedback: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Notes").font(.headline)
                    Spacer()
                    Button(lab.markedBar.map { "Marked bar \($0 + 1)" } ?? "Mark this moment") { lab.mark() }
                        .keyboardShortcut("m", modifiers: .command)
                        .help("Remember where you are, then write the note (⌘M)")
                }
                HStack(spacing: 4) {
                    ForEach(1...5, id: \.self) { n in
                        Button { lab.draftRating = (lab.draftRating == n ? nil : n) } label: {
                            Image(systemName: (lab.draftRating ?? 0) >= n ? "star.fill" : "star").font(.title3)
                        }
                        .buttonStyle(.borderless)
                    }
                }
                TagGrid(selection: $lab.draftTags, tags: LabModel.tagChoices)
                TextEditor(text: $lab.draft)
                    .font(.body)
                    .frame(minHeight: 86)
                    .overlay(alignment: .topLeading) {
                        if lab.draft.isEmpty {
                            Text("What did you notice? Anything you'd change?")
                                .foregroundStyle(.tertiary).padding(.top, 1).padding(.leading, 5).allowsHitTesting(false)
                        }
                    }
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.3)))
                    .onChange(of: lab.draft) { _, new in if lab.markedBar == nil && !new.isEmpty { lab.mark() } }
                HStack {
                    Button("Save note") { lab.saveNote() }
                        .keyboardShortcut(.return, modifiers: .command)
                    Text("⌘↩").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(16)
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                Text("Saved notes").font(.headline)
                if lab.notes.isEmpty {
                    Text("Nothing yet.").foregroundStyle(.secondary)
                }
                List(lab.notes.prefix(60)) { note in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(note.worldTitle) · bar \((note.markedBar ?? note.bar) + 1) · \(note.section)")
                            .font(.caption).foregroundStyle(.secondary)
                        let meta = ([note.rating.map { "\($0)/5" }].compactMap { $0 } + note.tags).joined(separator: " · ")
                        if !meta.isEmpty { Text(meta).font(.caption) }
                        if !note.note.isEmpty { Text(note.note) }
                    }
                    .padding(.vertical, 2)
                }
                .listStyle(.plain)
            }
            .padding(16)
            .frame(width: 260)
        }
    }
}

struct TagGrid: View {
    @Binding var selection: Set<String>
    let tags: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 6, alignment: .leading)], alignment: .leading, spacing: 6) {
            ForEach(tags, id: \.self) { tag in
                let on = selection.contains(tag)
                Button {
                    if on { selection.remove(tag) } else { selection.insert(tag) }
                } label: {
                    Text(tag).font(.caption)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Capsule().fill(on ? Color.accentColor.opacity(0.85) : Color.secondary.opacity(0.15)))
                        .foregroundStyle(on ? Color.white : Color.primary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

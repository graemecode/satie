import Foundation

/// Deterministic Mulberry32 PRNG matching the exact seeded variation behavior of Soft Light.
public struct SeededRNG: Sendable {
    private var state: UInt32

    public init(seed: UInt32) {
        self.state = seed
    }

    public mutating func nextUnit() -> Double {
        state &+= 0x6D2B79F5
        var t = state
        t = (t ^ (t >> 15)) &* (t | 1)
        t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
        let out = t ^ (t >> 14)
        return Double(out) / 4_294_967_296.0
    }

    public mutating func between(_ low: Double, _ high: Double) -> Double {
        low + (high - low) * nextUnit()
    }

    public mutating func nextInt(_ upperBound: Int) -> Int {
        guard upperBound > 1 else { return 0 }
        return min(upperBound - 1, Int(nextUnit() * Double(upperBound)))
    }
}

public enum ScoredBellKind: Sendable, Equatable {
    case figure
    case melody
    case glint
    /// Low Sun: electric-piano comping chord tone
    case comp
    /// Low Sun: plucked bass note
    case bass
    /// Low Sun: drum hit; `midi` is the General MIDI percussion note (see `GrooveDrum`)
    case drum
}

public enum ScoredSustainKind: Sendable, Equatable {
    case bass
    case pad
    case strings
}

public struct ScoredBellEvent: Sendable, Equatable {
    public let kind: ScoredBellKind
    public let at: Double        // seconds from bar start
    public let midi: Int
    public let duration: Double  // seconds
    public let velocity: Double
    public let level: Double
    public let pan: Double       // -1 ... +1

    public init(kind: ScoredBellKind, at: Double, midi: Int, duration: Double, velocity: Double, level: Double, pan: Double) {
        self.kind = kind
        self.at = at
        self.midi = midi
        self.duration = duration
        self.velocity = velocity
        self.level = level
        self.pan = pan
    }
}

public struct ScoredSustainEvent: Sendable, Equatable {
    public let kind: ScoredSustainKind
    public let at: Double        // seconds from bar start (may be slightly negative for legato lead-in)
    public let midi: Int
    public let duration: Double  // seconds
    public let level: Double
    public let pan: Double

    public init(kind: ScoredSustainKind, at: Double, midi: Int, duration: Double, level: Double, pan: Double) {
        self.kind = kind
        self.at = at
        self.midi = midi
        self.duration = duration
        self.level = level
        self.pan = pan
    }
}

public struct ComposedBar: Sendable, Equatable {
    public let barIndex: Int
    public let barInForm: Int
    public let pass: Int
    public let chordName: String
    public let rootMidi: Int
    public let secondsPerBeat: Double
    public let secondsPerBar: Double
    public let bells: [ScoredBellEvent]
    public let sustained: [ScoredSustainEvent]
    public let didSwapFigure: Bool
    public let didOracleJump: Bool
    public let corpusIndex: Int
    public let allowedPitchClasses: Set<Int>
    /// Eno incommensurate prime-length (5, 7, 11, 13 bar) macro evolution curves ∈ [0, 1]
    public let macroFilterHorizon: Double
    public let macroSpaceBloom: Double
    public let macroResonance: Double
}

/// Pure, deterministic, audio-free score generator for Satie's soundscapes.
/// Pass 0 plays the iconic 32-bar harmonic form; Pass 1+ navigates an O(m) IRCAM Factor Oracle
/// with a Symbolic Constraint Grammar over curated 64-bar multi-climate corpora so multi-hour
/// sessions wander with nostalgic callbacks, strict key purity, and zero 32-bar loop fatigue.
public enum SatieScore {
    public struct ChordDef: Sendable {
        public let name: String
        public let root: Int
        public let figure: [Int]
        public let held: [Int]
        public let role: HarmonicRole

        public init(name: String, root: Int, figure: [Int], held: [Int], role: HarmonicRole = .tonic) {
            self.name = name
            self.root = root
            self.figure = figure
            self.held = held
            self.role = role
        }
    }

    public static let barsPerForm = 32
    public static let shortestLateNoteSeconds = 0.5

    // MARK: - Soft Light (Focus: 32-bar A Major, 72 BPM — exact progression & voicings)

    private static let chordA    = ChordDef(name: "A",    root: 45, figure: [57, 64, 71, 64, 73, 64, 71, 68], held: [57, 64, 68, 73], role: .tonic)
    private static let chordFsm  = ChordDef(name: "F#m",  root: 42, figure: [54, 61, 69, 61, 71, 64, 69, 61], held: [54, 61, 64, 69], role: .mediant)
    private static let chordD    = ChordDef(name: "D",    root: 50, figure: [50, 57, 66, 64, 73, 64, 66, 57], held: [57, 62, 66, 73], role: .subdominant)
    private static let chordEsus = ChordDef(name: "Esus", root: 52, figure: [52, 59, 64, 69, 73, 69, 64, 59], held: [59, 64, 69, 73], role: .suspended)
    private static let chordE    = ChordDef(name: "E",    root: 52, figure: [52, 59, 64, 68, 71, 68, 64, 59], held: [59, 64, 68, 71], role: .dominant)
    private static let chordBm   = ChordDef(name: "Bm",   root: 47, figure: [59, 66, 69, 66, 74, 66, 73, 69], held: [59, 62, 66, 73], role: .subdominant)
    private static let chordCsm  = ChordDef(name: "C#m",  root: 49, figure: [56, 64, 68, 64, 71, 68, 64, 59], held: [56, 59, 64, 68], role: .mediant)
    private static let chordE6   = ChordDef(name: "E6",   root: 52, figure: [52, 59, 64, 68, 73, 68, 64, 61], held: [59, 64, 68, 73], role: .dominant)
    private static let chordA6   = ChordDef(name: "A6",   root: 45, figure: [57, 64, 69, 64, 73, 66, 69, 64], held: [57, 64, 66, 73], role: .tonic)

    private static let softLightForm: [ChordDef] = [
        chordA, chordA, chordFsm, chordFsm, chordD, chordD, chordEsus, chordE,
        chordA, chordA, chordFsm, chordFsm, chordD, chordD, chordEsus, chordE,
        chordBm, chordBm, chordCsm, chordCsm, chordD, chordD, chordE6, chordEsus,
        chordA, chordA, chordFsm, chordFsm, chordD, chordE, chordA6, chordA,
    ]

    private static let softLightClimateB: [ChordDef] = [
        chordA6, chordCsm, chordD, chordA, chordBm, chordEsus, chordFsm, chordD,
        chordA, chordE6, chordFsm, chordCsm, chordD, chordBm, chordEsus, chordA6,
        chordFsm, chordD, chordA, chordE, chordBm, chordCsm, chordD, chordEsus,
        chordA6, chordFsm, chordD, chordBm, chordCsm, chordEsus, chordA, chordA6,
    ]

    private static let softLightMelody: [[(Double, Int, Double)]] = [
        [], [], [], [(2, 76, 2)], [], [(1, 73, 3)], [], [(1, 68, 3)],
        [(0, 76, 3)], [(1, 80, 1), (2, 78, 2)], [(0, 73, 3)], [(2, 76, 2)],
        [(0, 78, 2), (2, 76, 2)], [(1, 73, 3)], [(0, 71, 3)], [(0, 71, 1), (1, 68, 3)],
        [(0, 78, 3)], [(1, 81, 1), (2, 78, 2)], [(0, 76, 3)], [(1, 80, 1), (2, 76, 2)],
        [(0, 81, 2), (2, 78, 2)], [(1, 85, 3)], [(0, 83, 2), (2, 80, 2)], [(0, 81, 3)],
        [(0, 81, 3)], [(1, 85, 1), (2, 83, 2)], [(0, 81, 2), (2, 76, 2)], [(2, 73, 2)],
        [(0, 78, 1.5), (1.5, 81, 2.5)], [(1, 76, 1), (2, 71, 2)], [(0, 73, 4)], [],
    ]

    public static let fullnessCurve: [Double] = [
        0.80, 0.80, 0.80, 0.80, 0.80, 0.80, 0.80, 0.80,
        0.92, 0.92, 0.92, 0.92, 0.92, 0.92, 0.92, 0.92,
        1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00,
        0.95, 0.95, 0.92, 0.90, 0.88, 0.86, 0.82, 0.80,
    ]
    private static let softLightFullness = fullnessCurve

    private static let softLightStringSwell: [Double] = [
        0.22, 0.22, 0.22, 0.22, 0.22, 0.22, 0.22, 0.22,
        0.45, 0.50, 0.55, 0.60, 0.66, 0.72, 0.78, 0.84,
        0.92, 0.96, 1.00, 1.00, 1.00, 0.96, 0.92, 0.86,
        0.74, 0.66, 0.58, 0.50, 0.42, 0.34, 0.28, 0.22,
    ]

    // A major pentatonic glints (E6, F#6, A6, B6, C#7, E7)
    private static let softLightGlints: [Int] = [88, 90, 93, 95, 97, 100]

    // MARK: - Late Light (sibling of Soft Light: 32 bars in F major, 68 BPM)
    // Built like Soft Light (a fixed, written composition; a continuous eighth-note arpeggio; strings that
    // swell into the middle; gentle variation on later passes) but with its own harmony: a descending
    // IV–iii–ii–I line (B♭maj9, Am7, Gm9, Fmaj7) instead of Soft Light's I–vi–IV–V, and its own melody.

    private static let llBbM9 = ChordDef(name: "Bbmaj9", root: 46, figure: [58, 65, 69, 72, 74, 72, 69, 65], held: [58, 62, 65, 69], role: .subdominant)
    private static let llAm7  = ChordDef(name: "Am7",    root: 45, figure: [57, 64, 67, 72, 76, 72, 67, 64], held: [57, 60, 64, 67], role: .mediant)
    private static let llGm9  = ChordDef(name: "Gm9",    root: 43, figure: [55, 62, 65, 69, 70, 69, 65, 62], held: [55, 58, 62, 65], role: .subdominant)
    private static let llGm7  = ChordDef(name: "Gm7",    root: 43, figure: [55, 62, 65, 70, 74, 70, 65, 62], held: [55, 58, 62, 65], role: .subdominant)
    private static let llFM7  = ChordDef(name: "Fmaj7",  root: 41, figure: [53, 60, 64, 69, 72, 69, 64, 60], held: [53, 57, 60, 64], role: .tonic)
    private static let llCsus = ChordDef(name: "Csus4",  root: 48, figure: [55, 60, 65, 67, 72, 67, 65, 60], held: [55, 60, 65, 67], role: .suspended)
    private static let llC    = ChordDef(name: "C",      root: 48, figure: [55, 60, 64, 67, 72, 67, 64, 60], held: [55, 60, 64, 67], role: .dominant)
    private static let llDm9  = ChordDef(name: "Dm9",    root: 38, figure: [50, 57, 64, 65, 69, 65, 64, 57], held: [53, 57, 60, 64], role: .mediant)
    private static let llBbM7 = ChordDef(name: "Bbmaj7", root: 46, figure: [58, 62, 65, 69, 74, 69, 65, 62], held: [58, 62, 65, 69], role: .subdominant)

    private static let lateLightForm: [ChordDef] = [
        llBbM9, llAm7, llGm9, llFM7, llBbM9, llAm7, llGm7, llCsus,     // A: the descending line, ending suspended
        llBbM9, llAm7, llGm9, llFM7, llDm9, llDm9, llBbM7, llC,        // A': the line, then a turn through Dm9
        llDm9, llAm7, llBbM7, llFM7, llGm9, llAm7, llBbM9, llCsus,     // B: higher, building gently
        llBbM9, llAm7, llGm9, llFM7, llBbM9, llAm7, llGm7, llFM7,      // A'': settling home
    ]
    private static let lateLightClimateB: [ChordDef] = [
        llDm9, llAm7, llBbM9, llFM7, llGm9, llAm7, llBbM7, llCsus,
        llBbM9, llFM7, llGm9, llAm7, llDm9, llBbM9, llGm7, llC,
        llAm7, llDm9, llBbM7, llFM7, llGm9, llBbM9, llAm7, llCsus,
        llBbM9, llAm7, llDm9, llFM7, llGm9, llAm7, llBbM9, llFM7,
    ]

    // (beat, MIDI, beats) per bar of the form, written against the chords above
    private static let lateLightMelody: [[(Double, Int, Double)]] = [
        [], [], [], [(2, 72, 2)],                                   // C5 pickup
        [(0, 74, 2), (2, 77, 2)], [(0, 76, 3), (3, 74, 1)],         // D5 F5 | E5 D5
        [(0, 74, 2), (2, 70, 2)], [(0, 72, 2), (2, 77, 2)],         // D5 B♭4 | C5 F5
        [(0, 81, 3), (3, 79, 1)], [(0, 76, 4)],                     // A5 G5 | E5
        [(1, 74, 1), (2, 77, 2)], [(0, 76, 2), (2, 72, 2)],         // D5 F5 | E5 C5
        [(0, 77, 3), (3, 76, 1)], [(0, 74, 4)],                     // F5 E5 | D5
        [(0, 70, 2), (2, 74, 2)], [(0, 76, 3)],                     // B♭4 D5 | E5
        [(0, 81, 2), (2, 77, 2)], [(0, 79, 3), (3, 76, 1)],         // B: A5 F5 | G5 E5
        [(0, 77, 2), (2, 74, 1), (3, 72, 1)], [(0, 69, 4)],         // F5 D5 C5 | A4
        [(0, 70, 1), (1, 72, 1), (2, 74, 2)], [(0, 76, 2), (2, 79, 2)], // B♭4 C5 D5 | E5 G5
        [(0, 81, 3), (3, 77, 1)], [(0, 79, 4)],                     // A5 F5 | G5 (the gentle peak)
        [(0, 77, 2), (2, 74, 2)], [(0, 72, 3), (3, 76, 1)],         // A'': F5 D5 | C5 E5
        [(0, 74, 2), (2, 70, 2)], [(0, 72, 4)],                     // D5 B♭4 | C5
        [(2, 74, 2)], [(0, 72, 2), (2, 69, 2)],                     // D5 | C5 A4
        [(0, 70, 4)], [(0, 69, 3)],                                 // B♭4 | A4
    ]

    // F major pentatonic glints (C6, D6, F6, G6, A6, C7)
    private static let lateLightGlints: [Int] = [84, 86, 89, 91, 93, 96]

    // MARK: - Soir d'Été (Impressionist sibling of Soft Light: 32 bars in Eb Major / Ab Lydian, 62 BPM)
    // Winner of 12 synthesized candidates graded against the 21 public-domain Impressionist MIDI files
    // in samples/impressionist/ (Debussy, Ravel, Satie, Fauré, Albéniz): floating Abmaj7#11 Lydian
    // suspensions, mediant-third and whole-step 9th/11th root motions (0.908 corpus similarity),
    // zero 6-note corpus quotes, and a written cantabile melody over felt piano, concert harp & cello.

    private static let sdAbM7s11 = ChordDef(name: "Abmaj7#11", root: 44, figure: [56, 60, 63, 67, 74, 67, 63, 60], held: [56, 60, 63, 67], role: .subdominant)
    private static let sdAbM9    = ChordDef(name: "Abmaj9",    root: 44, figure: [56, 63, 67, 70, 72, 70, 67, 63], held: [56, 60, 63, 67], role: .subdominant)
    private static let sdGm7     = ChordDef(name: "Gm7",       root: 43, figure: [55, 62, 65, 67, 70, 67, 65, 62], held: [55, 58, 62, 65], role: .mediant)
    private static let sdFm9     = ChordDef(name: "Fm9",       root: 41, figure: [53, 60, 63, 67, 72, 67, 63, 60], held: [53, 56, 60, 63], role: .subdominant)
    private static let sdEbM9    = ChordDef(name: "Ebmaj9",    root: 39, figure: [51, 58, 62, 65, 70, 65, 62, 58], held: [51, 55, 58, 62], role: .tonic)
    private static let sdEb69    = ChordDef(name: "Eb6/9",     root: 39, figure: [51, 58, 60, 65, 67, 65, 60, 58], held: [51, 55, 60, 65], role: .tonic)
    private static let sdCm9     = ChordDef(name: "Cm9",       root: 48, figure: [48, 55, 58, 62, 67, 62, 58, 55], held: [51, 55, 58, 62], role: .mediant)
    private static let sdCm11    = ChordDef(name: "Cm11",      root: 48, figure: [48, 55, 60, 62, 65, 62, 58, 55], held: [51, 55, 58, 65], role: .mediant)
    private static let sdBb9sus  = ChordDef(name: "Bb9sus4",   root: 46, figure: [58, 63, 65, 70, 72, 70, 65, 63], held: [58, 60, 63, 65], role: .suspended)
    private static let sdAb13s11 = ChordDef(name: "Abmaj13#11", root: 44, figure: [56, 62, 63, 65, 67, 65, 63, 62], held: [56, 60, 62, 65], role: .subdominant)

    private static let soirDeteForm: [ChordDef] = [
        sdAbM7s11, sdGm7, sdFm9, sdEbM9, sdAbM9, sdCm9, sdBb9sus, sdEb69,      // A: Lydian arrival, planing down to Ebmaj9
        sdAbM7s11, sdGm7, sdCm9, sdFm9, sdEbM9, sdGm7, sdAb13s11, sdAbM9,      // A': mediant turn through Ravel Abmaj13#11 glow
        sdCm11, sdGm7, sdAbM7s11, sdEb69, sdFm9, sdGm7, sdAb13s11, sdBb9sus,   // B: luminous Jardin féerique climax via Abmaj13#11 -> Bb9sus4
        sdAbM7s11, sdGm7, sdFm9, sdCm9, sdAbM9, sdBb9sus, sdEb69, sdEbM9,      // A'': settling dusk cadence home
    ]

    private static let soirDeteClimateB: [ChordDef] = [
        sdGm7, sdAbM7s11, sdCm9, sdFm9, sdEbM9, sdAb13s11, sdBb9sus, sdGm7,
        sdFm9, sdEbM9, sdCm11, sdAbM9, sdGm7, sdAb13s11, sdEb69, sdAbM7s11,
        sdCm9, sdFm9, sdGm7, sdAbM9, sdEbM9, sdAb13s11, sdCm11, sdAbM7s11,
        sdGm7, sdFm9, sdEb69, sdCm9, sdAbM9, sdBb9sus, sdEb69, sdEbM9,
    ]

    // Written cantabile melody (asymmetric Impressionist phrasing; verified 0 6-note matches across 21 MIDI files & 0 vs Soft/Late Light)
    static let soirDeteMelody: [[(Double, Int, Double)]] = [
        [], [(2.5, 74, 1.5)], [(0.0, 72, 3.5)], [(1.0, 70, 3.0)],
        [(0.0, 75, 2.5), (2.5, 79, 1.5)], [(0.0, 74, 3.5)], [(1.0, 72, 1.5), (2.5, 70, 1.5)], [(0.0, 67, 4.0)],
        [(1.5, 74, 1.5), (3.0, 77, 1.0)], [(0.0, 74, 3.5)], [(1.0, 72, 1.5), (2.5, 75, 1.5)], [(0.0, 68, 3.5)],
        [(1.0, 70, 2.0), (3.0, 74, 1.0)], [(0.0, 77, 3.0)], [(0.5, 72, 2.0), (2.5, 75, 1.5)], [(0.0, 75, 4.0)],
        [(1.0, 77, 1.5), (2.5, 79, 1.5)], [(0.0, 74, 3.5)], [(0.5, 79, 2.0), (2.5, 75, 1.5)], [(0.0, 74, 3.5)],
        [(1.0, 72, 1.5), (2.5, 77, 1.5)], [(0.0, 79, 2.5), (2.5, 82, 1.5)], [(0.0, 77, 1.5), (1.5, 80, 2.5)], [(0.0, 77, 4.0)],
        [(1.5, 74, 1.5), (3.0, 75, 1.0)], [(0.0, 74, 3.5)], [(1.0, 72, 2.0), (3.0, 68, 1.0)], [(0.0, 67, 3.5)],
        [(1.5, 72, 1.5), (3.0, 70, 1.0)], [(0.5, 74, 3.0)], [(0.0, 70, 4.0)], [],
    ]

    // Eb major pentatonic harp glints (Bb5, C6, Eb6, F6, G6, Bb6)
    private static let soirDeteGlints: [Int] = [82, 84, 87, 89, 91, 94]

    // MARK: - Kinetic Pulse (104 BPM D Dorian / F Lydian driving arpeggios)

    private static let chordDm9  = ChordDef(name: "Dm9",   root: 38, figure: [50, 57, 60, 64, 69, 64, 60, 57], held: [50, 57, 60, 64], role: .tonic)
    private static let chordFmaj = ChordDef(name: "Fmaj7", root: 41, figure: [53, 60, 64, 67, 72, 67, 64, 60], held: [53, 57, 60, 64], role: .mediant)
    private static let chordCadd = ChordDef(name: "Cadd9", root: 48, figure: [55, 60, 62, 67, 72, 67, 62, 60], held: [55, 60, 62, 67], role: .suspended)
    private static let chordG6   = ChordDef(name: "G6",    root: 43, figure: [55, 59, 62, 64, 67, 64, 62, 59], held: [55, 59, 62, 64], role: .subdominant)
    private static let chordAm7  = ChordDef(name: "Am7",   root: 45, figure: [57, 60, 64, 67, 72, 67, 64, 60], held: [57, 60, 64, 67], role: .mediant)

    private static let pulseForm: [ChordDef] = [
        chordDm9, chordDm9, chordFmaj, chordFmaj, chordCadd, chordCadd, chordG6, chordG6,
        chordDm9, chordDm9, chordFmaj, chordFmaj, chordAm7, chordAm7, chordCadd, chordG6,
        chordFmaj, chordFmaj, chordG6, chordG6, chordAm7, chordAm7, chordCadd, chordG6,
        chordDm9, chordDm9, chordFmaj, chordCadd, chordG6, chordAm7, chordDm9, chordDm9,
    ]
    private static let pulseClimateB: [ChordDef] = [
        chordAm7, chordG6, chordFmaj, chordDm9, chordCadd, chordG6, chordAm7, chordFmaj,
        chordDm9, chordCadd, chordG6, chordFmaj, chordAm7, chordCadd, chordDm9, chordG6,
        chordFmaj, chordAm7, chordCadd, chordDm9, chordG6, chordFmaj, chordAm7, chordCadd,
        chordDm9, chordFmaj, chordG6, chordAm7, chordCadd, chordFmaj, chordG6, chordDm9,
    ]
    private static let dorianGlints: [Int] = [81, 84, 86, 88, 91, 93]

    // MARK: - Rain & Glass (60 BPM Hiroshi Yoshimura 'Green' F Lydian / C Major9 kankyō ongaku)

    private static let chordFmaj9 = ChordDef(name: "Fmaj7#11", root: 41, figure: [53, 60, 64, 67, 71, 72, 64, 60], held: [53, 60, 64, 67], role: .tonic)
    private static let chordCmaj9 = ChordDef(name: "Cadd9", root: 48, figure: [55, 60, 62, 67, 71, 67, 64, 60], held: [55, 60, 62, 67], role: .suspended)
    private static let chordDm11  = ChordDef(name: "Dm9",   root: 38, figure: [50, 57, 60, 64, 67, 64, 60, 57], held: [50, 57, 60, 64], role: .subdominant)
    private static let chordAm9   = ChordDef(name: "Am7",   root: 45, figure: [57, 60, 64, 67, 71, 67, 64, 60], held: [57, 60, 64, 67], role: .mediant)

    private static let rainForm: [ChordDef] = [
        chordFmaj9, chordFmaj9, chordCmaj9, chordCmaj9, chordFmaj9, chordFmaj9, chordAm9, chordAm9,
        chordDm11, chordDm11, chordCmaj9, chordCmaj9, chordFmaj9, chordFmaj9, chordCmaj9, chordCmaj9,
        chordAm9, chordAm9, chordFmaj9, chordFmaj9, chordDm11, chordDm11, chordCmaj9, chordCmaj9,
        chordFmaj9, chordFmaj9, chordAm9, chordAm9, chordDm11, chordCmaj9, chordFmaj9, chordFmaj9,
    ]
    private static let rainClimateB: [ChordDef] = [
        chordDm11, chordDm11, chordFmaj9, chordFmaj9, chordAm9, chordAm9, chordCmaj9, chordCmaj9,
        chordFmaj9, chordAm9, chordDm11, chordCmaj9, chordFmaj9, chordFmaj9, chordDm11, chordCmaj9,
        chordAm9, chordCmaj9, chordFmaj9, chordDm11, chordAm9, chordFmaj9, chordCmaj9, chordDm11,
        chordFmaj9, chordCmaj9, chordAm9, chordDm11, chordFmaj9, chordAm9, chordCmaj9, chordFmaj9,
    ]
    private static let rainGlints: [Int] = [79, 81, 84, 86, 88, 91]

    // MARK: - Gymnopédie / Drift (54 BPM Gmaj7 <-> Dmaj7 nocturnal spaciousness)

    private static let chordGmaj7 = ChordDef(name: "Gmaj7", root: 43, figure: [55, 59, 62, 66, 71, 66, 62, 59], held: [55, 59, 62, 66], role: .tonic)
    private static let chordDmaj7 = ChordDef(name: "Dmaj7", root: 38, figure: [50, 57, 61, 66, 69, 66, 61, 57], held: [50, 57, 61, 66], role: .subdominant)
    private static let chordEm9   = ChordDef(name: "Em9",   root: 40, figure: [52, 59, 62, 66, 71, 66, 62, 59], held: [52, 59, 62, 66], role: .mediant)
    private static let chordA9sus = ChordDef(name: "A9sus", root: 45, figure: [57, 62, 64, 67, 71, 67, 64, 62], held: [57, 62, 64, 67], role: .suspended)

    private static let driftForm: [ChordDef] = [
        chordGmaj7, chordGmaj7, chordDmaj7, chordDmaj7, chordGmaj7, chordGmaj7, chordDmaj7, chordDmaj7,
        chordEm9, chordEm9, chordA9sus, chordA9sus, chordDmaj7, chordDmaj7, chordGmaj7, chordGmaj7,
        chordEm9, chordEm9, chordGmaj7, chordGmaj7, chordA9sus, chordA9sus, chordDmaj7, chordDmaj7,
        chordGmaj7, chordGmaj7, chordDmaj7, chordDmaj7, chordEm9, chordA9sus, chordGmaj7, chordDmaj7,
    ]
    private static let driftClimateB: [ChordDef] = [
        chordEm9, chordEm9, chordDmaj7, chordDmaj7, chordGmaj7, chordA9sus, chordEm9, chordDmaj7,
        chordGmaj7, chordGmaj7, chordEm9, chordA9sus, chordDmaj7, chordGmaj7, chordEm9, chordDmaj7,
        chordA9sus, chordGmaj7, chordDmaj7, chordEm9, chordGmaj7, chordA9sus, chordDmaj7, chordDmaj7,
        chordEm9, chordGmaj7, chordA9sus, chordDmaj7, chordGmaj7, chordEm9, chordDmaj7, chordGmaj7,
    ]
    private static let driftGlints: [Int] = [83, 86, 88, 90, 93, 95]

    // MARK: - Still (58 BPM Zero-Ego Study: Non-Resolving Pentatonic & Suspended 9ths — Dmitry Evgrafov / Endel Study)

    // Still has its own D-pentatonic sus/quartal palette, so it never shares chords with Rain.
    private static let stillDsus2 = ChordDef(name: "Dsus2", root: 38, figure: [50, 57, 62, 64, 69, 64, 62, 57], held: [50, 57, 62, 64], role: .tonic)
    private static let stillBm11  = ChordDef(name: "Bm11",  root: 47, figure: [59, 64, 66, 69, 71, 69, 66, 64], held: [54, 57, 64, 66], role: .mediant)
    private static let stillGadd9 = ChordDef(name: "Gadd9", root: 43, figure: [55, 59, 62, 64, 69, 64, 62, 59], held: [55, 62, 64, 69], role: .subdominant)
    private static let stillAsus4 = ChordDef(name: "Asus4", root: 45, figure: [57, 62, 64, 69, 71, 69, 64, 62], held: [57, 62, 64, 69], role: .suspended)
    private static let stillEm11  = ChordDef(name: "Em11",  root: 40, figure: [52, 57, 59, 62, 66, 62, 59, 57], held: [52, 57, 62, 66], role: .mediant)

    private static let stillForm: [ChordDef] = [
        stillDsus2, stillDsus2, stillGadd9, stillGadd9, stillBm11, stillBm11, stillAsus4, stillAsus4,
        stillEm11, stillEm11, stillGadd9, stillGadd9, stillDsus2, stillDsus2, stillAsus4, stillAsus4,
        stillGadd9, stillGadd9, stillDsus2, stillDsus2, stillBm11, stillBm11, stillEm11, stillEm11,
        stillAsus4, stillAsus4, stillGadd9, stillGadd9, stillDsus2, stillDsus2, stillEm11, stillDsus2,
    ]
    private static let stillClimateB: [ChordDef] = [
        stillBm11, stillBm11, stillGadd9, stillGadd9, stillDsus2, stillDsus2, stillAsus4, stillEm11,
        stillGadd9, stillDsus2, stillBm11, stillAsus4, stillEm11, stillBm11, stillGadd9, stillDsus2,
        stillAsus4, stillGadd9, stillBm11, stillEm11, stillDsus2, stillAsus4, stillGadd9, stillBm11,
        stillEm11, stillDsus2, stillAsus4, stillGadd9, stillBm11, stillEm11, stillDsus2, stillAsus4,
    ]
    private static let stillGlints: [Int] = [74, 76, 78, 81, 83, 86]

    // MARK: - Low Sun (88 BPM D Dorian groove: electric piano, flatwound bass, brushed kit)
    // Dorian i–IV color with a Mixolydian bVII and rootless voicings. All original; the playlist
    // informed only the overall tempo, mode and chord-quality statistics, never a progression.

    private static let lsDm9  = ChordDef(name: "Dm9",  root: 38, figure: [50, 57, 60, 64, 65, 69, 72, 64], held: [53, 57, 60, 64], role: .tonic)
    private static let lsG69  = ChordDef(name: "G6/9", root: 43, figure: [55, 59, 62, 64, 69, 64, 62, 59], held: [59, 62, 64, 69], role: .subdominant)
    private static let lsFma9 = ChordDef(name: "Fmaj9", root: 41, figure: [53, 57, 60, 64, 67, 64, 60, 57], held: [57, 60, 64, 67], role: .mediant)
    private static let lsC69  = ChordDef(name: "C6/9", root: 36, figure: [48, 55, 57, 62, 64, 62, 57, 55], held: [52, 55, 57, 62], role: .suspended)
    private static let lsAm11 = ChordDef(name: "Am11", root: 45, figure: [57, 60, 64, 67, 69, 67, 64, 62], held: [55, 60, 62, 64], role: .dominant)
    private static let lsEm7  = ChordDef(name: "Em7",  root: 40, figure: [52, 55, 59, 62, 64, 62, 59, 55], held: [55, 59, 62, 64], role: .mediant)

    private static let lowSunForm: [ChordDef] = [
        lsDm9, lsDm9, lsG69, lsG69, lsDm9, lsDm9, lsG69, lsG69,
        lsFma9, lsFma9, lsC69, lsC69, lsDm9, lsDm9, lsAm11, lsAm11,
        lsDm9, lsDm9, lsG69, lsG69, lsFma9, lsFma9, lsG69, lsG69,
        lsEm7, lsEm7, lsFma9, lsFma9, lsG69, lsG69, lsAm11, lsAm11,
    ]
    private static let lowSunClimateB: [ChordDef] = [
        lsAm11, lsAm11, lsDm9, lsDm9, lsFma9, lsFma9, lsC69, lsC69,
        lsG69, lsG69, lsDm9, lsDm9, lsEm7, lsEm7, lsFma9, lsFma9,
        lsDm9, lsDm9, lsC69, lsC69, lsG69, lsG69, lsAm11, lsAm11,
        lsFma9, lsFma9, lsEm7, lsEm7, lsDm9, lsDm9, lsG69, lsG69,
    ]
    // D minor pentatonic glints, an octave above the electric piano
    private static let lowSunGlints: [Int] = [74, 77, 79, 81, 84, 86]

    // MARK: - After Hours / Velvet (68 BPM 12/8 slow-burn F minor: dark Rhodes, upright bass, Harmon-mute trumpet, strings)

    private static let vFm9    = ChordDef(name: "Fm9",     root: 41, figure: [53, 56, 60, 63, 67, 63, 60, 56], held: [56, 60, 63, 67], role: .tonic)
    private static let vDbM9   = ChordDef(name: "Dbmaj9",  root: 37, figure: [49, 56, 60, 63, 65, 63, 60, 56], held: [53, 56, 60, 63], role: .subdominant)
    private static let vBbm11  = ChordDef(name: "Bbm11",   root: 46, figure: [58, 61, 63, 65, 68, 65, 63, 61], held: [56, 58, 61, 63], role: .subdominant)
    private static let vCm11    = ChordDef(name: "Cm11",    root: 48, figure: [55, 58, 60, 63, 65, 63, 60, 58], held: [55, 58, 60, 63], role: .mediant)
    private static let vAbM9   = ChordDef(name: "Abmaj9",  root: 44, figure: [56, 60, 63, 67, 70, 67, 63, 60], held: [56, 60, 63, 67], role: .mediant)
    private static let vC7sus  = ChordDef(name: "C7sus4",  root: 48, figure: [53, 55, 58, 60, 65, 60, 58, 55], held: [53, 55, 58, 63], role: .suspended)

    private static let velvetForm: [ChordDef] = [
        vFm9, vFm9, vDbM9, vDbM9, vBbm11, vBbm11, vC7sus, vC7sus,
        vFm9, vFm9, vAbM9, vAbM9, vDbM9, vDbM9, vCm11, vC7sus,
        vBbm11, vBbm11, vFm9, vFm9, vDbM9, vDbM9, vAbM9, vC7sus,
        vFm9, vFm9, vDbM9, vDbM9, vBbm11, vC7sus, vFm9, vFm9,
    ]
    private static let velvetClimateB: [ChordDef] = [
        vDbM9, vDbM9, vCm11, vCm11, vBbm11, vBbm11, vFm9, vFm9,
        vAbM9, vAbM9, vDbM9, vDbM9, vBbm11, vC7sus, vFm9, vFm9,
        vCm11, vCm11, vBbm11, vBbm11, vDbM9, vDbM9, vC7sus, vC7sus,
        vFm9, vAbM9, vDbM9, vDbM9, vBbm11, vC7sus, vFm9, vFm9,
    ]
    private static let velvetGlints: [Int] = [72, 75, 77, 80, 82, 84]

    // MARK: - Night Drive (122 BPM A Natural Minor — RÜFÜS DU SOL × Fred again.. Melodic Deep House)

    private static let ndAm9  = ChordDef(name: "Am9",   root: 45, figure: [57, 60, 64, 67, 71, 67, 64, 60], held: [57, 60, 64, 71], role: .tonic)
    private static let ndFM9  = ChordDef(name: "Fmaj9", root: 41, figure: [53, 57, 60, 64, 67, 64, 60, 57], held: [53, 57, 60, 64], role: .subdominant)
    private static let ndCM9  = ChordDef(name: "Cmaj9", root: 48, figure: [55, 60, 62, 64, 67, 64, 62, 60], held: [55, 60, 62, 67], role: .mediant)
    private static let ndG6   = ChordDef(name: "G6",    root: 43, figure: [55, 59, 62, 64, 67, 64, 62, 59], held: [55, 59, 62, 64], role: .dominant)
    private static let ndDm9  = ChordDef(name: "Dm9",   root: 38, figure: [50, 57, 60, 64, 65, 64, 60, 57], held: [53, 57, 60, 64], role: .subdominant)
    private static let ndEm7  = ChordDef(name: "Em7",   root: 40, figure: [52, 55, 59, 62, 64, 62, 59, 55], held: [55, 59, 62, 64], role: .mediant)

    private static let nightDriveForm: [ChordDef] = [
        ndAm9, ndAm9, ndFM9, ndFM9, ndCM9, ndCM9, ndG6, ndG6,
        ndAm9, ndAm9, ndFM9, ndFM9, ndDm9, ndDm9, ndEm7, ndEm7,
        ndFM9, ndFM9, ndG6,  ndG6,  ndAm9, ndAm9, ndCM9, ndCM9,
        ndDm9, ndDm9, ndFM9, ndFM9, ndG6,  ndG6,  ndAm9, ndAm9,
    ]
    private static let nightDriveClimateB: [ChordDef] = [
        ndFM9, ndFM9, ndCM9, ndCM9, ndG6,  ndG6,  ndAm9, ndAm9,
        ndDm9, ndDm9, ndEm7, ndEm7, ndFM9, ndFM9, ndG6,  ndG6,
        ndAm9, ndAm9, ndEm7, ndEm7, ndFM9, ndFM9, ndCM9, ndCM9,
        ndDm9, ndDm9, ndG6,  ndG6,  ndAm9, ndAm9, ndFM9, ndAm9,
    ]
    private static let nightDriveGlints: [Int] = [76, 79, 81, 84, 86, 88]

    // MARK: - Black Circuit (126 BPM F# Natural Minor — Trent Reznor × Joy Orbison Dark 2-Step Pulse)

    private static let bcFsm9  = ChordDef(name: "F#m9",  root: 42, figure: [54, 57, 61, 64, 68, 64, 61, 57], held: [54, 57, 61, 68], role: .tonic)
    private static let bcDM9   = ChordDef(name: "Dmaj9", root: 38, figure: [50, 54, 57, 61, 64, 61, 57, 54], held: [50, 54, 57, 61], role: .subdominant)
    private static let bcBm11  = ChordDef(name: "Bm11",  root: 47, figure: [59, 62, 64, 66, 69, 66, 64, 62], held: [54, 57, 59, 64], role: .subdominant)
    private static let bcCsm7  = ChordDef(name: "C#m7",  root: 49, figure: [56, 59, 61, 64, 68, 64, 61, 56], held: [56, 59, 61, 64], role: .dominant)
    private static let bcE6    = ChordDef(name: "E6",    root: 40, figure: [52, 56, 59, 61, 64, 61, 59, 56], held: [52, 56, 59, 61], role: .mediant)
    private static let bcAadd9 = ChordDef(name: "Aadd9", root: 45, figure: [57, 59, 61, 64, 69, 64, 61, 59], held: [57, 59, 61, 64], role: .mediant)

    private static let blackCircuitForm: [ChordDef] = [
        bcFsm9, bcFsm9, bcDM9,  bcDM9,  bcBm11, bcBm11, bcCsm7, bcCsm7,
        bcFsm9, bcFsm9, bcE6,   bcE6,   bcDM9,  bcDM9,  bcCsm7, bcCsm7,
        bcDM9,  bcDM9,  bcE6,   bcE6,   bcFsm9, bcFsm9, bcAadd9, bcAadd9,
        bcBm11, bcBm11, bcDM9,  bcDM9,  bcCsm7, bcCsm7, bcFsm9, bcFsm9,
    ]
    private static let blackCircuitClimateB: [ChordDef] = [
        bcDM9,  bcDM9,  bcCsm7, bcCsm7, bcBm11, bcBm11, bcFsm9, bcFsm9,
        bcE6,   bcE6,   bcDM9,  bcDM9,  bcAadd9, bcCsm7, bcFsm9, bcFsm9,
        bcBm11, bcBm11, bcE6,   bcE6,   bcFsm9, bcFsm9, bcDM9,  bcCsm7,
        bcFsm9, bcAadd9, bcDM9, bcDM9,  bcBm11, bcCsm7, bcFsm9, bcFsm9,
    ]
    private static let blackCircuitGlints: [Int] = [73, 76, 78, 81, 83, 85]

    // MARK: - Creek (84 BPM G Major / C Lydian — Hiroshi Yoshimura 'GREEN' sunlit marimba water motion)

    private static let ckCM9s11 = ChordDef(name: "Cmaj9#11", root: 48, figure: [55, 60, 62, 66, 67, 71, 67, 62], held: [55, 60, 62, 66], role: .subdominant)
    private static let ckG69    = ChordDef(name: "G6/9",     root: 43, figure: [55, 59, 62, 64, 69, 64, 62, 59], held: [55, 59, 64, 69], role: .tonic)
    private static let ckEm11   = ChordDef(name: "Em11",     root: 40, figure: [52, 59, 62, 64, 69, 64, 62, 59], held: [55, 59, 62, 69], role: .mediant)
    private static let ckD69    = ChordDef(name: "D6/9",     root: 38, figure: [50, 57, 59, 64, 66, 64, 59, 57], held: [54, 57, 59, 64], role: .dominant)
    private static let ckAm11   = ChordDef(name: "Am11",     root: 45, figure: [57, 60, 62, 67, 71, 67, 62, 60], held: [57, 60, 62, 67], role: .subdominant)

    private static let creekForm: [ChordDef] = [
        ckCM9s11, ckCM9s11, ckG69, ckG69, ckEm11, ckEm11, ckD69, ckD69,
        ckCM9s11, ckCM9s11, ckAm11, ckAm11, ckG69, ckG69, ckD69, ckD69,
        ckAm11, ckAm11, ckCM9s11, ckCM9s11, ckEm11, ckEm11, ckD69, ckD69,
        ckCM9s11, ckCM9s11, ckG69, ckG69, ckAm11, ckD69, ckG69, ckG69,
    ]
    private static let creekClimateB: [ChordDef] = [
        ckG69, ckG69, ckEm11, ckEm11, ckCM9s11, ckCM9s11, ckD69, ckD69,
        ckAm11, ckAm11, ckG69, ckG69, ckCM9s11, ckD69, ckEm11, ckEm11,
        ckCM9s11, ckCM9s11, ckD69, ckD69, ckG69, ckG69, ckAm11, ckAm11,
        ckEm11, ckCM9s11, ckD69, ckD69, ckAm11, ckD69, ckG69, ckG69,
    ]
    private static let creekGlints: [Int] = [74, 76, 79, 81, 83, 86]

    // MARK: - Moss Garden (66 BPM D Major / G Lydian — Hiroshi Yoshimura 'GREEN' glassy stillness)

    private static let mgGM9s11 = ChordDef(name: "Gmaj9#11", root: 43, figure: [55, 59, 61, 66, 69, 66, 61, 59], held: [55, 59, 61, 66], role: .subdominant)
    private static let mgDadd9  = ChordDef(name: "Dadd9",    root: 38, figure: [50, 57, 61, 64, 66, 64, 61, 57], held: [54, 57, 61, 64], role: .tonic)
    private static let mgBm11   = ChordDef(name: "Bm11",     root: 47, figure: [59, 62, 64, 66, 69, 66, 64, 62], held: [57, 59, 62, 64], role: .mediant)
    private static let mgA6sus  = ChordDef(name: "A6sus4",   root: 45, figure: [57, 62, 64, 66, 69, 66, 64, 62], held: [57, 62, 64, 66], role: .suspended)
    private static let mgEm9    = ChordDef(name: "Em9",      root: 40, figure: [52, 59, 62, 66, 67, 66, 62, 59], held: [55, 59, 62, 66], role: .subdominant)

    private static let mossGardenForm: [ChordDef] = [
        mgGM9s11, mgGM9s11, mgDadd9, mgDadd9, mgBm11, mgBm11, mgA6sus, mgA6sus,
        mgGM9s11, mgGM9s11, mgEm9, mgEm9, mgDadd9, mgDadd9, mgA6sus, mgA6sus,
        mgBm11, mgBm11, mgGM9s11, mgGM9s11, mgEm9, mgEm9, mgA6sus, mgA6sus,
        mgGM9s11, mgGM9s11, mgDadd9, mgDadd9, mgEm9, mgA6sus, mgDadd9, mgDadd9,
    ]
    private static let mossGardenClimateB: [ChordDef] = [
        mgDadd9, mgDadd9, mgBm11, mgBm11, mgGM9s11, mgGM9s11, mgA6sus, mgA6sus,
        mgEm9, mgEm9, mgDadd9, mgDadd9, mgGM9s11, mgA6sus, mgBm11, mgBm11,
        mgGM9s11, mgGM9s11, mgA6sus, mgA6sus, mgDadd9, mgDadd9, mgEm9, mgEm9,
        mgBm11, mgGM9s11, mgA6sus, mgA6sus, mgEm9, mgA6sus, mgDadd9, mgDadd9,
    ]
    private static let mossGardenGlints: [Int] = [74, 76, 78, 81, 83, 86]

    // MARK: - Precomputed Multi-Climate Factor Oracles (64-bar corpus per world, built once in O(m))

    private struct ModeOraclePack: Sendable {
        let corpus: [ChordDef]
        let roles: [HarmonicRole]
        let oracle: HarmonicFactorOracle
        let glints: [Int]

        init(primary: [ChordDef], secondary: [ChordDef], glints: [Int]) {
            let full = primary + secondary
            self.corpus = full
            self.roles = full.map(\.role)
            self.oracle = HarmonicFactorOracle(symbols: full.map(\.name))
            self.glints = glints
        }
    }

    private static let focusPack = ModeOraclePack(primary: softLightForm, secondary: softLightClimateB, glints: softLightGlints)
    private static let lateLightPack = ModeOraclePack(primary: lateLightForm, secondary: lateLightClimateB, glints: lateLightGlints)
    private static let soirDetePack = ModeOraclePack(primary: soirDeteForm, secondary: soirDeteClimateB, glints: soirDeteGlints)
    private static let pulsePack = ModeOraclePack(primary: pulseForm, secondary: pulseClimateB, glints: dorianGlints)
    private static let rainPack  = ModeOraclePack(primary: rainForm, secondary: rainClimateB, glints: rainGlints)
    private static let driftPack = ModeOraclePack(primary: driftForm, secondary: driftClimateB, glints: driftGlints)
    private static let stillPack = ModeOraclePack(primary: stillForm, secondary: stillClimateB, glints: stillGlints)
    private static let lowSunPack = ModeOraclePack(primary: lowSunForm, secondary: lowSunClimateB, glints: lowSunGlints)
    private static let velvetPack = ModeOraclePack(primary: velvetForm, secondary: velvetClimateB, glints: velvetGlints)
    private static let nightDrivePack = ModeOraclePack(primary: nightDriveForm, secondary: nightDriveClimateB, glints: nightDriveGlints)
    private static let blackCircuitPack = ModeOraclePack(primary: blackCircuitForm, secondary: blackCircuitClimateB, glints: blackCircuitGlints)
    private static let creekPack = ModeOraclePack(primary: creekForm, secondary: creekClimateB, glints: creekGlints)
    private static let mossGardenPack = ModeOraclePack(primary: mossGardenForm, secondary: mossGardenClimateB, glints: mossGardenGlints)

    private static func oraclePack(for mode: FocusSoundscape) -> ModeOraclePack {
        switch mode {
        case .focus: return focusPack
        case .creek: return creekPack
        case .mossGarden: return mossGardenPack
        case .lateLight: return lateLightPack
        case .soirDete: return soirDetePack
        case .pulse: return pulsePack
        case .nightDrive: return nightDrivePack
        case .blackCircuit: return blackCircuitPack
        case .rain:  return rainPack
        case .drift: return driftPack
        case .still, .dive: return stillPack
        case .groove: return lowSunPack
        case .velvet: return velvetPack
        case .loops, .furniture, .gymnopedies, .gnossiennes, .sarabandes, .debussy, .faure, .scriabin: return stillPack // unused: these worlds play Satie's own bars
        }
    }

    public static func factorOracle(for mode: FocusSoundscape) -> HarmonicFactorOracle {
        oraclePack(for: mode).oracle
    }

    // MARK: - Timing

    public static func tempoBPM(for mode: FocusSoundscape) -> Double {
        switch mode {
        case .focus: return 72.0
        case .creek: return 84.0       // Hiroshi Yoshimura 'GREEN' sunlit marimba water motion
        case .mossGarden: return 66.0  // Hiroshi Yoshimura 'GREEN' glassy morning stillness
        case .lateLight: return 68.0
        case .soirDete: return 62.0
        case .pulse: return 108.0 // 1.80 beats/s -> exact 8:1 phase-lock with 14.40 Hz beta shimmer
        case .nightDrive: return 122.0 // RÜFÜS DU SOL × Fred again.. melodic deep house
        case .blackCircuit: return 126.0 // Trent Reznor × Joy Orbison dark UK 2-step pulse
        case .rain:  return 60.0
        case .drift: return 54.0
        case .still, .dive: return 58.0
        case .groove: return 88.0
        case .velvet: return 68.0
        case .loops: return 60.0
        case .furniture: return 66.0
        case .gymnopedies: return 66.0
        case .gnossiennes: return 56.0
        case .sarabandes: return 54.0
        case .debussy: return 60.0
        case .faure: return 56.0
        case .scriabin: return 50.0
        }
    }

    public static func secondsPerBeat(for mode: FocusSoundscape) -> Double {
        60.0 / tempoBPM(for: mode)
    }

    public static func secondsPerBar(for mode: FocusSoundscape) -> Double {
        4.0 * secondsPerBeat(for: mode)
    }

    // Gentle circadian transposition (keeps Soft Light in pure A major during daytime,
    // shifts gently +2 semitones in bright Morning for Pulse/Drift, -2 semitones at Night for warm calm).
    private static func circadianShift(mode: FocusSoundscape, phase: CircadianPhase) -> Int {
        switch (mode, phase) {
        case (.focus, .night): return -2 // G major warmth at night
        case (.focus, _):      return 0  // Exact A major Soft Light
        case (.lateLight, .night): return -2 // E♭ major at night
        case (.soirDete, .night):  return -2 // D♭ major / G♭ Lydian at night
        case (.pulse, .morning): return 2
        case (.pulse, .night):   return -2
        case (.drift, .night):   return -2
        case (.still, .night):   return -2
        case (.groove, .morning): return 2  // E Dorian
        case (.groove, .night):   return -2 // C Dorian
        case (.velvet, .night):   return -2 // Eb minor velvet midnight
        default:               return 0
        }
    }

    private static func stringNotes(for chord: ChordDef, inMiddle: Bool) -> (Int, Int) {
        let top = chord.held.last ?? (chord.root + 24)
        let below = chord.held.count >= 2 ? chord.held[chord.held.count - 2] : (chord.root + 19)
        let high = (top >= 68 ? top : top + 12) + (inMiddle ? 12 : 0)
        let low = below >= 61 ? below : below + 12
        return (high, low)
    }

    // MARK: - Compose Bar

    public static func composeBar(
        mode: FocusSoundscape,
        barIndex: Int,
        circadian: CircadianPhase = .afternoon,
        intensity: SoundIntensity = .flow,
        rng: inout SeededRNG
    ) -> ComposedBar {
        var transientNav: ScoreOracleNavigator? = nil
        return composeBarInternal(
            mode: mode,
            barIndex: barIndex,
            circadian: circadian,
            intensity: intensity,
            rng: &rng,
            navigator: &transientNav
        )
    }

    public static func composeBar(
        mode: FocusSoundscape,
        barIndex: Int,
        circadian: CircadianPhase = .afternoon,
        intensity: SoundIntensity = .flow,
        rng: inout SeededRNG,
        navigator: inout ScoreOracleNavigator
    ) -> ComposedBar {
        var optNav: ScoreOracleNavigator? = navigator
        let result = composeBarInternal(
            mode: mode,
            barIndex: barIndex,
            circadian: circadian,
            intensity: intensity,
            rng: &rng,
            navigator: &optNav
        )
        if let updated = optNav {
            navigator = updated
        }
        return result
    }

    private static func composeBarInternal(
        mode: FocusSoundscape,
        barIndex: Int,
        circadian: CircadianPhase,
        intensity: SoundIntensity,
        rng: inout SeededRNG,
        navigator: inout ScoreOracleNavigator?
    ) -> ComposedBar {
        if mode == .loops {
            return SatieLoops.composeBar(barIndex: barIndex, shift: circadian == .night ? -2 : 0, rng: &rng)
        }
        if mode == .furniture {
            if navigator != nil {
                var state = navigator!.furniture
                let composed = SatieLanguage.composeBar(barIndex: barIndex, intensity: intensity, rng: &rng, state: &state)
                navigator!.furniture = state
                return composed
            }
            // Callers without a navigator (tests): replay the walk from the start
            var state = FurnitureState()
            var walkRNG = SeededRNG(seed: 42)
            var last: ComposedBar? = nil
            for b in 0...max(0, barIndex) {
                last = SatieLanguage.composeBar(barIndex: b, intensity: intensity, rng: &walkRNG, state: &state)
            }
            return last!
        }
        if let collection = SatieRepertoire.collection(for: mode) {
            var cursor = navigator?.repertoire ?? SatieRepertoire.statelessCursor(collection: collection, barIndex: barIndex)
            let composed = SatieRepertoire.composeBar(mode: mode, collection: collection, barIndex: barIndex,
                                                      intensity: intensity, rng: &rng, cursor: &cursor)
            navigator?.repertoire = cursor
            return composed
        }
        let bar = ((barIndex % barsPerForm) + barsPerForm) % barsPerForm
        let pass = max(0, barIndex / barsPerForm)
        let section = bar / 8
        let spb = secondsPerBeat(for: mode)
        let barLen = 4.0 * spb
        let shift = circadianShift(mode: mode, phase: circadian)

        let pack = oraclePack(for: mode)
        let corpus = pack.corpus
        let glints = pack.glints

        // Resolve corpus bar via Factor Oracle + Symbolic Constraint Grammar on Pass 1+
        let corpusIdx: Int
        let didOracleJump: Bool
        if var nav = navigator {
            let step = nav.nextCorpusIndex(
                mode: mode,
                barIndex: barIndex,
                oracle: pack.oracle,
                roles: pack.roles,
                rng: &rng
            )
            navigator = nav
            corpusIdx = step.corpusIndex
            didOracleJump = step.didJump
        } else if pass == 0 {
            corpusIdx = bar
            didOracleJump = false
        } else {
            // Stateless Pass 1+ callers still traverse deterministic Factor Oracle suffix links
            let baseIdx = ((barIndex % corpus.count) + corpus.count) % corpus.count
            let targets = pack.oracle.recombinationTargets(from: baseIdx)
            if !targets.isEmpty && (barIndex % 2 == 0) && rng.nextUnit() < 0.42 {
                corpusIdx = targets[rng.nextInt(targets.count)]
                didOracleJump = (corpusIdx != baseIdx)
            } else {
                corpusIdx = baseIdx
                didOracleJump = false
            }
        }

        // Brian Eno incommensurate prime-length macro cycles (5, 7, 11, 13 bars -> 5,005-bar non-repeating arc)
        let bD = Double(barIndex)
        let cyc5  = 0.5 + 0.5 * sin(2.0 * Double.pi * bD / 5.0)
        let cyc7  = 0.5 + 0.5 * sin(2.0 * Double.pi * bD / 7.0 + 0.9)
        let cyc11 = 0.5 + 0.5 * sin(2.0 * Double.pi * bD / 11.0 + 1.8)
        let cyc13 = 0.5 + 0.5 * sin(2.0 * Double.pi * bD / 13.0 + 2.7)
        let macroFilterHorizon = 0.55 + 0.45 * (0.6 * cyc5 + 0.4 * cyc13)
        let macroSpaceBloom    = 0.35 + 0.65 * cyc7
        let macroResonance     = 0.25 + 0.75 * (0.5 * cyc11 + 0.5 * cyc5)
        let maSilenceWindow    = (barIndex > 1 && cyc11 > 0.88) // Authentic Japanese Ma (間) breathing rest

        let chord = corpus[corpusIdx]
        let fullness = softLightFullness[bar]
        let partnerIdx = (corpusIdx % 2 == 0) ? min(corpusIdx + 1, corpus.count - 1) : max(corpusIdx - 1, 0)
        let partner = corpus[partnerIdx]
        let pairChanges = partner.held != chord.held

        var allowed = Set<Int>()
        allowed.insert((chord.root + shift) % 12)
        for m in chord.figure { allowed.insert(((m + shift) % 12 + 12) % 12) }
        for m in chord.held { allowed.insert(((m + shift) % 12 + 12) % 12) }
        for g in glints { allowed.insert(((g + shift) % 12 + 12) % 12) }

        var bells: [ScoredBellEvent] = []
        var sustained: [ScoredSustainEvent] = []
        var figure = chord.figure
        var didSwap = false

        // Odd-bar gentle inversion (from Soft Light)
        if bar % 2 == 1 && figure.count >= 6 {
            let second = figure[1] + 12
            let third = figure[3]
            figure[3] = figure[5]
            figure[5] = second <= 76 ? second : third
        }

        // Pass 2+: harmony-preserving intra-bar figure swap (30% chance)
        if pass > 0 && rng.nextUnit() < 0.30 && figure.count >= 8 {
            let first = 1 + rng.nextInt(7)
            let other = 1 + rng.nextInt(7)
            if first != other {
                figure.swapAt(first, other)
                didSwap = true
            }
        }

        // Mode-specific rhythmic & textural orchestration (modulated live by SoundIntensity)
        let extraSparse = (intensity == .still)
        let extraDeep   = (intensity == .deep)
        switch mode {
        case .loops, .furniture, .gymnopedies, .gnossiennes, .sarabandes, .debussy, .faure, .scriabin:
            break // composed by SatieRepertoire before reaching here
        case .soirDete:
            soirDeteBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section, corpusIdx: corpusIdx,
                spb: spb, barLen: barLen, chord: chord, shift: shift, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc11: cyc11, cyc13: cyc13, maSilenceWindow: maSilenceWindow,
                rng: &rng, allowed: &allowed, bells: &bells, sustained: &sustained
            )
        case .creek:
            creekBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section,
                spb: spb, barLen: barLen, chord: chord, shift: shift, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc11: cyc11, cyc13: cyc13, maSilenceWindow: maSilenceWindow,
                rng: &rng, allowed: &allowed, bells: &bells, sustained: &sustained
            )
        case .mossGarden:
            mossGardenBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section,
                spb: spb, barLen: barLen, chord: chord, shift: shift, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc11: cyc11, cyc13: cyc13, maSilenceWindow: maSilenceWindow,
                rng: &rng, allowed: &allowed, bells: &bells, sustained: &sustained
            )
        case .focus, .lateLight:
            for (step, rawMidi) in figure.enumerated() {
                if (section == 0 || section == 3) && (step == 2 || step == 5) { continue }
                if extraSparse && (step == 1 || step == 4 || step == 7) { continue }
                let accent = (step == 0 || step == 3 || step == 6) ? 1.0 : 0.68
                let velocity = accent * rng.between(0.86, 1.0)
                let at = max(0.0, Double(step) * 0.5 * spb + rng.between(-0.004, 0.008))
                let midi = rawMidi + shift
                bells.append(ScoredBellEvent(
                    kind: .figure,
                    at: at,
                    midi: midi,
                    duration: 0.60,
                    velocity: velocity,
                    level: 0.145 * velocity * fullness,
                    pan: -0.38 + 0.11 * Double(step % 4)
                ))
                if section == 2 && (step == 0 || step == 4) && midi + 12 <= 76 {
                    bells.append(ScoredBellEvent(
                        kind: .figure,
                        at: at + 0.014,
                        midi: midi + 12,
                        duration: 0.45,
                        velocity: 0.48,
                        level: 0.028,
                        pan: 0.26
                    ))
                }
                if section == 3 && bar < 30 && (step == 1 || step == 5) {
                    bells.append(ScoredBellEvent(
                        kind: .figure,
                        at: at + 0.25 * spb,
                        midi: midi - 12,
                        duration: 0.50,
                        velocity: 0.50,
                        level: 0.034,
                        pan: 0.30
                    ))
                }
            }

            // Sparse lyrical melody (20% dropout, 12% octave lift, and Factor Oracle chord-tone harmonization on Pass 1+)
            if pass == 0 || rng.nextUnit() >= 0.20 {
                let melodySlot = corpusIdx % barsPerForm
                let chordPcs = Set(chord.figure.map { (($0 % 12) + 12) % 12 } + chord.held.map { (($0 % 12) + 12) % 12 })
                let melodyTable = mode == .lateLight ? lateLightMelody : (mode == .soirDete ? soirDeteMelody : softLightMelody)
                for (beat, written, beats) in melodyTable[melodySlot] {
                    var melodicNote = written
                    if pass > 0 && corpusIdx != bar {
                        let wPc = ((written % 12) + 12) % 12
                        if !chordPcs.contains(wPc) {
                            // Snap smoothly to nearest chord/figure tone within the same register for seamless voice-leading
                            var best = written
                            var bestDist = 99
                            for candidateBase in chord.figure {
                                for oct in [-12, 0, 12, 24] {
                                    let cand = candidateBase + oct
                                    let dist = abs(cand - written)
                                    if dist < bestDist {
                                        bestDist = dist
                                        best = cand
                                    }
                                }
                            }
                            melodicNote = best
                        }
                    }
                    let lifted = (pass > 0 && melodicNote <= 74 && rng.nextUnit() < 0.10) ? melodicNote + 12 : melodicNote
                    let midi = lifted + shift
                    allowed.insert(((midi % 12) + 12) % 12)
                    let velocity = rng.between(0.88, 1.0)
                    bells.append(ScoredBellEvent(
                        kind: .melody,
                        at: beat * spb + rng.between(0.0, 0.012),
                        midi: midi,
                        duration: beats * spb,
                        velocity: velocity,
                        level: 0.185 * velocity,
                        pan: 0.16
                    ))
                }
            }

            // Random off-grid high-octave glints removed: pitched-up harp/glass notes at unquantized times read as OS notifications.

        case .pulse:
            // Donato Dozzy / Floating Points hypnotic arpeggio + polyrhythmic 3:4 Buchla vactrol counter-plucks
            for (step, rawMidi) in figure.enumerated() {
                if section == 0 && step == 7 { continue }
                let accent = (step == 0 || step == 3 || step == 6) ? 1.0 : 0.62
                let velocity = accent * rng.between(0.84, 1.0)
                // Subtle micro-swing (+10ms on odd 8ths) gives warm analog groove
                let swingOffset = (step % 2 == 1) ? 0.010 : 0.0
                let at = max(0.0, Double(step) * 0.5 * spb + swingOffset + rng.between(-0.002, 0.004))
                let midi = rawMidi + shift
                bells.append(ScoredBellEvent(
                    kind: .figure,
                    at: at,
                    midi: midi,
                    duration: 0.42,
                    velocity: velocity,
                    level: 0.145 * velocity * fullness,
                    pan: -0.60 + 0.40 * Double(step % 4)
                ))
            }
            // Polyrhythmic 3-against-4 Buchla LPG counter-plucks (displaced across the 4-beat bar)
            let polyOffsets: [Double] = [0.0, 1.3333, 2.6667]
            for (idx, beatPos) in polyOffsets.enumerated() {
                if section == 0 && idx == 2 { continue }
                if pass > 0 && rng.nextUnit() < 0.25 { continue }
                let rawMidi = figure[(idx * 2 + (bar % 3)) % figure.count]
                let midi = rawMidi + 12 + shift
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: beatPos * spb + 0.006,
                    midi: midi,
                    duration: 0.34,
                    velocity: rng.between(0.55, 0.85),
                    level: 0.068 * fullness * (0.75 + 0.25 * cyc13),
                    pan: idx == 1 ? -0.48 : 0.48
                ))
            }

        case .rain:
            // Hiroshi Yoshimura 'Green': sparse resonant crystal singing bowls floating inside 3-layer rainfall
            if !maSilenceWindow && (bar % 2 == 0 || rng.nextUnit() < 0.42) {
                let idx = rng.nextInt(min(5, figure.count))
                let midi = figure[idx] + shift
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: rng.between(0.15, barLen * 0.62),
                    midi: midi,
                    duration: 1.85,
                    velocity: rng.between(0.58, 0.82),
                    level: 0.095 * fullness,
                    pan: rng.between(-0.48, 0.48)
                ))
            }

        case .drift:
            // Gymnopédie / Sakamoto '12' felt piano: authentic Japanese Ma (間) negative space + luminous phrases
            if !maSilenceWindow {
                let stepsToPlay = (section == 0 || section == 3) ? [0, 4] : [0, 3, 6]
                for step in stepsToPlay where step < figure.count {
                    if pass > 0 && rng.nextUnit() < 0.24 { continue }
                    let velocity = rng.between(0.62, 0.88)
                    let at = Double(step) * 0.5 * spb + rng.between(-0.010, 0.022)
                    let octaveLift = (pass > 0 && step > 0 && figure[step] <= 72 && rng.nextUnit() < 0.14) ? 12 : 0
                    let midi = figure[step] + shift + octaveLift
                    bells.append(ScoredBellEvent(
                        kind: .melody,
                        at: max(0, at),
                        midi: midi,
                        duration: 1.95,
                        velocity: velocity,
                        level: 0.140 * velocity * fullness,
                        pan: step == 0 ? -0.24 : 0.28
                    ))
                }
            }

        case .groove:
            lowSunBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section, spb: spb, barLen: barLen,
                chord: chord, shift: shift, glints: glints, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc13: cyc13, rng: &rng, bells: &bells
            )

        case .velvet:
            velvetBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section, spb: spb, barLen: barLen,
                chord: chord, shift: shift, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc11: cyc11, cyc13: cyc13, rng: &rng,
                allowed: &allowed, bells: &bells, sustained: &sustained
            )

        case .nightDrive:
            nightDriveBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section, spb: spb, barLen: barLen,
                chord: chord, shift: shift, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc11: cyc11, cyc13: cyc13, rng: &rng,
                allowed: &allowed, bells: &bells, sustained: &sustained
            )

        case .blackCircuit:
            blackCircuitBar(
                barIndex: barIndex, bar: bar, pass: pass, section: section, spb: spb, barLen: barLen,
                chord: chord, shift: shift, intensity: intensity,
                cyc5: cyc5, cyc7: cyc7, cyc11: cyc11, cyc13: cyc13, rng: &rng,
                allowed: &allowed, bells: &bells, sustained: &sustained
            )

        case .still, .dive:
            // Zero-ego Study / Deep Reading: strictly non-resolving suspended pentatonic clouds,
            // zero melody hook, ultra-gentle harmonic presence so prefrontal cortex stays 100% on text/code
            if !maSilenceWindow && (bar % 2 == 0 || extraDeep) {
                let noteCount = extraSparse ? 1 : (extraDeep ? 2 : 1)
                for n in 0..<noteCount {
                    let idx = rng.nextInt(min(4, figure.count))
                    let midi = figure[idx] + shift
                    let at = (n == 0 ? rng.between(0.15, 0.85) : rng.between(barLen * 0.48, barLen * 0.75))
                    bells.append(ScoredBellEvent(
                        kind: .melody,
                        at: at,
                        midi: midi,
                        duration: 2.2,
                        velocity: rng.between(0.42, 0.65),
                        level: 0.088 * fullness,
                        pan: n == 0 ? -0.26 : 0.26
                    ))
                }
            }
        }

        // Sustained layers: warm bass, wide stereo pad, and 3-player wooden-body strings
        // (Soir d'Été, Velvet, Night Drive, Black Circuit, Creek, and Moss Garden write their own tailored sustained layers.)
        if mode != .soirDete && mode != .velvet && mode != .nightDrive && mode != .blackCircuit && mode != .creek && mode != .mossGarden {
        if bar % 2 == 0 && mode != .groove { // Low Sun has its own plucked bass line
            let bassScale: Double = (mode == .rain) ? 0.55 : (mode == .pulse ? 1.15 : 1.0)
            sustained.append(ScoredSustainEvent(
                kind: .bass,
                at: 0.0,
                midi: chord.root + shift,
                duration: 5.0 * spb,
                level: 0.105 * fullness * bassScale,
                pan: 0.0
            ))
        }

        let padScale: Double = (mode == .rain) ? 0.90 : (mode == .drift ? 0.85 : (mode == .still ? 0.82 : (mode == .groove ? 0.72 : 1.0)))
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.5,
                level: 0.016 * fullness * padScale,
                pan: 0.0
            ))
        }

        let inMiddle = (section == 1 || section == 2)
        if bar % 2 == 0 || pairChanges {
            let pairStart = bar - (bar % 2)
            let swell = 0.5 * (softLightStringSwell[pairStart] + softLightStringSwell[min(pairStart + 1, barsPerForm - 1)])
            let (high, low) = stringNotes(for: chord, inMiddle: inMiddle)
            let strDur = Double(pairChanges ? 1 : 2) * barLen
            let strScale: Double = (mode == .rain) ? 0.55 : (mode == .drift ? 1.25 : (mode == .groove ? (inMiddle ? 0.5 : 0.0) : 1.0))
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: high + shift,
                duration: strDur,
                level: 0.056 * swell * 0.72 * strScale,
                pan: 0.35
            ))
            if inMiddle {
                sustained.append(ScoredSustainEvent(
                    kind: .strings,
                    at: 0.0,
                    midi: low + shift,
                    duration: strDur,
                    level: 0.044 * swell * 0.72 * 0.42 * strScale,
                    pan: -0.35
                ))
            }
        }
        }

        return ComposedBar(
            barIndex: barIndex,
            barInForm: bar,
            pass: pass,
            chordName: chord.name,
            rootMidi: chord.root + shift,
            secondsPerBeat: spb,
            secondsPerBar: barLen,
            bells: bells,
            sustained: sustained,
            didSwapFigure: didSwap,
            didOracleJump: didOracleJump,
            corpusIndex: corpusIdx,
            allowedPitchClasses: allowed,
            macroFilterHorizon: macroFilterHorizon,
            macroSpaceBloom: macroSpaceBloom,
            macroResonance: macroResonance
        )
    }

    /// 1-bar common-tone "Ma" (間) concert-hall breath bridging two movements in a suite.
    /// Holds a single shared pivot tone + soft fifth in the hall reverb so key and tempo shifts feel seamless.
    /// One breathing bar between two movements of a suite: a single note both keys share, held over a soft pad.
    /// The note is computed, not looked up: a pitch class present in both the outgoing movement's last bar and the
    /// incoming movement's first bar (whatever the time of day transposes them to), preferring the incoming chord's
    /// root, then its fifth, then its third, placed near G4. With no shared note it falls back to the incoming root.
    public static func composeSuiteBridgeBar(
        from outgoing: FocusSoundscape,
        to incoming: FocusSoundscape,
        circadian: CircadianPhase = .afternoon,
        outgoingPitchClasses: Set<Int>,
        incomingFirstBar: ComposedBar
    ) -> ComposedBar {
        let incomingPCs = incomingFirstBar.allowedPitchClasses
        let root = ((incomingFirstBar.rootMidi % 12) + 12) % 12
        let shared = outgoingPitchClasses.isEmpty ? incomingPCs : outgoingPitchClasses.intersection(incomingPCs)
        let preference = [root, (root + 7) % 12, (root + 4) % 12, (root + 3) % 12, (root + 2) % 12, (root + 9) % 12]
        let pc = preference.first(where: { shared.contains($0) }) ?? shared.sorted().first ?? root
        var pivotMidi = 60 + pc
        if pivotMidi < 62 { pivotMidi += 12 }
        let spb = 0.5 * (secondsPerBeat(for: outgoing) + secondsPerBeat(for: incoming))
        let barLen = 3.5 * spb
        let bells: [ScoredBellEvent] = [
            ScoredBellEvent(kind: .melody, at: 0.15, midi: pivotMidi, duration: barLen * 0.95, velocity: 0.52, level: 0.115, pan: 0.0),
            ScoredBellEvent(kind: .figure, at: 0.18, midi: pivotMidi - 12, duration: barLen * 0.90, velocity: 0.46, level: 0.090, pan: -0.15),
        ]
        let sustained: [ScoredSustainEvent] = [
            ScoredSustainEvent(kind: .strings, at: 0.0, midi: pivotMidi - 12, duration: barLen * 1.10, level: 0.032, pan: -0.20),
            ScoredSustainEvent(kind: .pad, at: 0.0, midi: pivotMidi, duration: barLen * 1.05, level: 0.012, pan: 0.0),
        ]
        return ComposedBar(
            barIndex: 0,
            barInForm: 0,
            pass: 0,
            chordName: incoming.shortLabel,
            rootMidi: pivotMidi - 24,
            secondsPerBeat: spb,
            secondsPerBar: barLen,
            bells: bells,
            sustained: sustained,
            didSwapFigure: false,
            didOracleJump: false,
            corpusIndex: 0,
            allowedPitchClasses: [pc],
            macroFilterHorizon: 0.62,
            macroSpaceBloom: 0.72,
            macroResonance: 0.40
        )
    }

    /// Sleep-safe wake guard (exact `stillDue` design from Soft Light):
    /// skips ended bars, drops late bells, and trims active held notes so waking from sleep
    /// never dumps missed chords simultaneously or clicks.
    public static func stillDue(_ bar: ComposedBar, barStart: Double, now: Double) -> ComposedBar {
        if barStart + bar.secondsPerBar <= now {
            return ComposedBar(
                barIndex: bar.barIndex,
                barInForm: bar.barInForm,
                pass: bar.pass,
                chordName: bar.chordName,
                rootMidi: bar.rootMidi,
                secondsPerBeat: bar.secondsPerBeat,
                secondsPerBar: bar.secondsPerBar,
                bells: [],
                sustained: [],
                didSwapFigure: bar.didSwapFigure,
                didOracleJump: bar.didOracleJump,
                corpusIndex: bar.corpusIndex,
                allowedPitchClasses: bar.allowedPitchClasses,
                macroFilterHorizon: bar.macroFilterHorizon,
                macroSpaceBloom: bar.macroSpaceBloom,
                macroResonance: bar.macroResonance
            )
        }
        let late = max(0.0, now - barStart)
        let keptBells = bar.bells.filter { $0.at >= late }
        let keptSustained: [ScoredSustainEvent] = bar.sustained.compactMap { note in
            if note.at >= late { return note }
            let remaining = note.duration - (late - note.at)
            guard remaining >= shortestLateNoteSeconds else { return nil }
            return ScoredSustainEvent(
                kind: note.kind,
                at: late,
                midi: note.midi,
                duration: remaining,
                level: note.level,
                pan: note.pan
            )
        }
        return ComposedBar(
            barIndex: bar.barIndex,
            barInForm: bar.barInForm,
            pass: bar.pass,
            chordName: bar.chordName,
            rootMidi: bar.rootMidi,
            secondsPerBeat: bar.secondsPerBeat,
            secondsPerBar: bar.secondsPerBar,
            bells: keptBells,
            sustained: keptSustained,
            didSwapFigure: bar.didSwapFigure,
            didOracleJump: bar.didOracleJump,
            corpusIndex: bar.corpusIndex,
            allowedPitchClasses: bar.allowedPitchClasses,
            macroFilterHorizon: bar.macroFilterHorizon,
            macroSpaceBloom: bar.macroSpaceBloom,
            macroResonance: bar.macroResonance
        )
    }
}

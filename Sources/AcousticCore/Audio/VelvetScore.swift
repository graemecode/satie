import Foundation

/// After Hours (VELVET): slow-burn 68 BPM 12/8 midnight pocket in F minor.
///
/// Built for late-night atmosphere (Sade / D'Angelo / Miles Davis 'Ascenseur pour l'échafaud'):
/// - 68 BPM resting-heartbeat pulse subdivided into 12 triplet-8ths per bar (lush 12/8 sway).
/// - Wooden cross-stick / vintage snare drags ~22ms behind the beat over a muffled heartbeat kick.
/// - Dark syrupy Suitcase Fender Rhodes voicings with slow stereo sway + real Upright Contrabass Pizzicato.
/// - Whisper-sparse Harmon-mute Trumpet phrases (Miles Davis smoky midnight brass) answering in call-and-response.
/// - Deep Cello Section + intimate Solo Violin swells cradling the middle sections.
extension SatieScore {
    // 12/8 triplet hi-hat & cabasa contour (heavy-lidded sway: strong beat 1/4/7/10, whisper triplets between)
    private static let velvetHatAccent: [Double] = [
        0.82, 0.24, 0.56,   // beat 1 (1 - - la)
        0.78, 0.22, 0.52,   // beat 2
        0.80, 0.24, 0.58,   // beat 3
        0.76, 0.22, 0.62,   // beat 4 (lazy pickup into next bar)
    ]

    // 2-bar heartbeat kick patterns in 12/8 (12 triplet steps per bar)
    private static let velvetKickPatterns: [([Int], [Int])] = [
        ([0, 8],     [0, 5, 8]),
        ([0, 7, 11], [0, 8]),
        ([0, 5, 8],  [0, 8, 11]),
        ([0, 8],     [0, 6, 11]),
    ]

    // Slow, soulful 12/8 Rhodes comping: (triplet step, length in triplet steps, velocity scale)
    private static let velvetCompPatterns: [[(Int, Int, Double)]] = [
        [(0, 9, 0.90), (10, 2, 0.64)],
        [(0, 7, 0.88), (8, 4, 0.72)],
        [(0, 11, 0.86)],
        [(0, 6, 0.88), (7, 5, 0.74)],
    ]

    // Deep walking 12/8 upright contrabass lines: (triplet step, length, semitone offset snapped to F minor)
    private static let velvetBassPatterns: [[(Int, Int, Int)]] = [
        [(0, 6, 0), (8, 3, 7), (11, 1, 10)],
        [(0, 5, 0), (5, 3, 3), (8, 4, 7)],
        [(0, 7, 0), (8, 2, 5), (10, 2, 7)],
        [(0, 6, 0), (6, 2, 10), (8, 4, 7)],
    ]

    // Smoky Miles Davis Harmon-mute Trumpet phrases in F natural minor (strictly F, G, Ab, Bb, C, Db, Eb).
    // Generous rests keep every entrance intimate, magnetic, and never busy.
    // Each entry: (triplet step 0..11, MIDI note in Bb3..F5 sweet spot, length in triplet steps)
    private static let velvetHornPhrases: [[(Int, Int, Int)]] = [
        [], [], [(6, 68, 4), (10, 70, 2)], [(0, 72, 9)],                                 // A: Ab4 Bb4 -> C5 sigh
        [], [(6, 75, 4), (10, 72, 2)], [(0, 70, 6), (8, 68, 4)], [],                     // Eb5 C5 -> Bb4 Ab4
        [], [], [(3, 72, 5), (9, 75, 3)], [(0, 77, 8)],                                  // A': C5 Eb5 -> F5 bloom
        [], [(6, 75, 4), (10, 72, 2)], [(0, 70, 8)], [],                                 // Eb5 C5 -> Bb4 settle
        [], [(2, 72, 4), (8, 75, 4)], [(0, 77, 6), (8, 75, 4)], [(0, 72, 9)],            // B: C5 Eb5 -> F5 Eb5 -> C5
        [], [(6, 70, 4), (10, 68, 2)], [(0, 67, 8)], [],                                 // Bb4 Ab4 -> G4 smoky turn
        [], [], [(6, 72, 4), (10, 70, 2)], [(0, 68, 9)],                                 // A'': C5 Bb4 -> Ab4
        [], [(8, 67, 4)], [(0, 65, 9)], [],                                              // G4 -> F4 midnight home
    ]

    /// 0 = beatless, 1 = smoky light (cross-stick), 2 = full slow-burn pocket
    static func velvetEnergy(barIndex: Int, intensity: SoundIntensity) -> Int {
        let pass = barIndex / barsPerForm
        let section = (barIndex % barsPerForm) / 8
        let arcPass = pass % 4
        var energy: Int
        if barIndex < 4 {
            energy = barIndex < 2 ? 0 : 1
        } else if pass % 8 == 7 && section >= 2 {
            energy = 0 // lush beatless midnight breakdown
        } else if arcPass == 0 && section == 0 {
            energy = 1
        } else if arcPass == 3 && section == 3 {
            energy = 1
        } else {
            energy = 2
        }
        if intensity == .still { energy = min(energy, 1) }
        return energy
    }

    static func velvetBar(
        barIndex: Int,
        bar: Int,
        pass: Int,
        section: Int,
        spb: Double,
        barLen: Double,
        chord: ChordDef,
        shift: Int,
        intensity: SoundIntensity,
        cyc5: Double,
        cyc7: Double,
        cyc11: Double,
        cyc13: Double,
        rng: inout SeededRNG,
        allowed: inout Set<Int>,
        bells: inout [ScoredBellEvent],
        sustained: inout [ScoredSustainEvent]
    ) {
        let triplet = barLen / 12.0 // Exact 12/8 triplet-8th step
        // Shared slow human breath (±5 ms) + heavy-lidded D'Angelo / Sade drag on snare & keys
        let drift = 0.005 * sin(Double(barIndex) * 0.31 + 0.5 * sin(Double(barIndex) * 0.13))
        let snareLate = 0.022
        let keysLate = 0.014
        let bassLate = 0.007

        let sectionSerial = barIndex / 8
        let energy = velvetEnergy(barIndex: barIndex, intensity: intensity)
        let patternSeed = (sectionSerial &* 2654435761) & 0x7fffffff
        let kickPair = velvetKickPatterns[patternSeed % velvetKickPatterns.count]
        let kick = (bar % 2 == 0) ? kickPair.0 : kickPair.1
        let comp = velvetCompPatterns[(patternSeed / 5) % velvetCompPatterns.count]
        let bassPattern = velvetBassPatterns[(patternSeed / 19) % velvetBassPatterns.count]
        let barInSection = bar % 8
        let isResetBar = barInSection == 7
        let isTurnaroundBar = (barInSection == 3 || barInSection == 7)
        let lastBarOfChord = bar % 2 == 1

        // F natural minor pitch classes (unshifted)
        let fMinorPCs: Set<Int> = [5, 7, 8, 10, 0, 1, 3]

        // 1. SLOW-BURN 12/8 REAL ACOUSTIC KIT
        if energy > 0 {
            for step in kick {
                let v = step == 0 ? 0.88 : (step >= 10 ? 0.54 : 0.70)
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: max(0.0, Double(step) * triplet + drift),
                    midi: GrooveDrum.kick.rawValue,
                    duration: 0.36,
                    velocity: v * rng.between(0.92, 1.0),
                    level: 1.0,
                    pan: 0.0
                ))
            }
            // Heavy-lidded wooden cross-stick in light sections; soft vintage snare on beats 2 & 4 (steps 3 & 9) in full
            let backbeat: GrooveDrum = (energy == 2 && (section == 1 || section == 2)) ? .snare : .rim
            for step in [3, 9] {
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: Double(step) * triplet + snareLate + drift,
                    midi: backbeat.rawValue,
                    duration: 0.24,
                    velocity: rng.between(0.68, 0.80),
                    level: 1.0,
                    pan: 0.08
                ))
            }
            if energy == 2 {
                // Soft brushed ghost taps right before beat 2 or 4
                for step in [2, 8, 11] where rng.nextUnit() < (step == 11 ? (isTurnaroundBar ? 0.55 : 0.18) : 0.32) {
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: Double(step) * triplet + snareLate + drift,
                        midi: GrooveDrum.ghostSnare.rawValue,
                        duration: 0.14,
                        velocity: rng.between(0.16, 0.28),
                        level: 1.0,
                        pan: 0.10
                    ))
                }
            }
            // Sultry 12/8 triplet ride: silky closed hi-hat on 1-la-2-la-3-la-4-la + quiet cabasa whisper
            let hatSteps = (energy == 2) ? [0, 2, 3, 5, 6, 8, 9, 11] : [0, 3, 6, 9]
            for step in hatSteps {
                if isResetBar && step >= 6 { continue }
                let accent = velvetHatAccent[step]
                let v = accent * rng.between(0.84, 1.0) * (energy == 2 ? 0.66 : 0.56)
                let kind: GrooveDrum = (step % 3 == 0) ? .tightHat : .shaker
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: Double(step) * triplet + drift,
                    midi: kind.rawValue,
                    duration: 0.08,
                    velocity: v,
                    level: 1.0,
                    pan: kind == .tightHat ? -0.32 : -0.18
                ))
            }
            if energy == 2 && isTurnaroundBar && !isResetBar {
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: Double(11) * triplet + drift,
                    midi: GrooveDrum.openHat.rawValue,
                    duration: 0.42,
                    velocity: 0.44,
                    level: 1.0,
                    pan: -0.32
                ))
            }
        }

        // 2. DEEP UPRIGHT CONTRABASS PIZZICATO + FLATWOUND FOUNDATION
        if barIndex >= 1 {
            var root = chord.root + shift
            while root < 32 { root += 12 }
            while root > 43 { root -= 12 }
            if energy == 0 {
                bells.append(ScoredBellEvent(
                    kind: .bass,
                    at: bassLate,
                    midi: root,
                    duration: barLen * 0.92,
                    velocity: 0.60,
                    level: 1.0,
                    pan: 0.0
                ))
            } else {
                for (step, len, degree) in bassPattern {
                    var deg = degree
                    if lastBarOfChord && step >= 10 { deg = 7 }
                    if energy == 1 && step > 0 && step < 8 { continue }
                    if !fMinorPCs.contains(((root + deg - shift) % 12 + 12) % 12) { deg = 7 }
                    let midi = root + deg
                    allowed.insert(((midi % 12) + 12) % 12)
                    bells.append(ScoredBellEvent(
                        kind: .bass,
                        at: Double(step) * triplet + bassLate + drift,
                        midi: midi,
                        duration: Double(len) * triplet * 0.90,
                        velocity: (step == 0 ? 0.86 : 0.68) * rng.between(0.90, 1.0),
                        level: 1.0,
                        pan: 0.0
                    ))
                }
            }
        }

        // 3. DARK SYRUPY SUITCASE FENDER RHODES (lazily rolled 18ms per finger across warm stereo stage)
        var voicing = chord.held.map { ($0 < 54 ? $0 + 12 : $0) + shift }.sorted()
        if (sectionSerial % 3) == 1, let top = voicing.last { voicing.removeLast(); voicing.insert(top - 12, at: 0) }
        let compRhythm: [(Int, Int, Double)] = (energy == 0) ? [(0, 11, 0.72)] : comp
        for (hitIdx, (step, len, vScale)) in compRhythm.enumerated() {
            let vel = 0.56 * vScale * rng.between(0.90, 1.0) * (energy == 0 ? 0.85 : 1.0)
            for (n, midi) in voicing.enumerated() {
                let at = Double(step) * triplet + keysLate + drift + Double(n) * 0.018
                allowed.insert(((midi % 12) + 12) % 12)
                bells.append(ScoredBellEvent(
                    kind: .comp,
                    at: max(0.0, at),
                    midi: midi,
                    duration: Double(len) * triplet * 1.02,
                    velocity: vel * (n == voicing.count - 1 ? 1.0 : 0.90),
                    level: 1.0,
                    pan: -0.46 + 0.30 * Double(n) + (hitIdx % 2 == 0 ? -0.04 : 0.05)
                ))
            }
        }

        // 4. SMOKY MILES DAVIS HARMON-MUTE TRUMPET CALL-AND-RESPONSE (`.melody` -> CC0 Harmon-mute trumpet!)
        let hornActive = (barIndex >= 2) && (pass == 0 || pass % 3 != 2 || ((bar / 4 + pass) % 2 == 0))
        if hornActive && (pass == 0 || rng.nextUnit() >= 0.16) {
            let phrase = velvetHornPhrases[bar % velvetHornPhrases.count]
            for (step, rawMidi, len) in phrase {
                var m = rawMidi
                guard fMinorPCs.contains(((m % 12) + 12) % 12) else { continue }
                if pass > 0 && m <= 67 && rng.nextUnit() < 0.10 { m += 12 }
                let midi = m + shift
                allowed.insert(((midi % 12) + 12) % 12)
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: Double(step) * triplet + keysLate + drift + 0.016,
                    midi: midi,
                    duration: Double(len) * triplet * 1.18,
                    velocity: rng.between(0.56, 0.74),
                    level: 0.102 * (0.86 + 0.14 * cyc13),
                    pan: 0.24
                ))
            }
        }

        // 5. SUBTLE HARP HARMONIC SHIMMER ON SECTION TURNS (whisper-quiet nocturnal sparkle)
        if energy >= 1 && (bar % 4 == 0) && !isResetBar {
            let m = chord.figure[4] + shift
            allowed.insert(((m % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .glint,
                at: Double(6) * triplet + keysLate + drift,
                midi: m,
                duration: 2.2 * spb,
                velocity: 0.44,
                level: 0.042 * (0.80 + 0.20 * cyc7),
                pan: -0.36
            ))
        }

        // 6. LUSH DARK VELVET STRINGS & WARM PAD BED (Serge Gainsbourg / Sade luxury)
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.4,
                level: 0.010 * (0.78 + 0.22 * cyc5),
                pan: 0.0
            ))
        }

        // Warm low Cello Section cradling every chord change + dark Violin bloom in middle sections
        let inMiddle = (section == 1 || section == 2)
        let celloBase = chord.root + 12
        let celloMidi = (celloBase > 58 ? celloBase - 12 : celloBase) + shift
        sustained.append(ScoredSustainEvent(
            kind: .strings,
            at: 0.0,
            midi: celloMidi,
            duration: barLen + 0.70,
            level: 0.036 * (inMiddle ? 1.0 : 0.65),
            pan: -0.34
        ))
        if inMiddle {
            let top = chord.held.last ?? (chord.root + 24)
            let highMidi = (top >= 67 ? top : top + 12) + shift
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: highMidi,
                duration: barLen + 0.80,
                level: 0.034 * (0.80 + 0.20 * cyc11),
                pan: 0.30
            ))
        }
    }
}

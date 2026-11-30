import Foundation

/// High-momentum coding movements for the PULSE suite:
/// - Night Drive (122 BPM, A natural minor): RÜFÜS DU SOL × Fred again.. melodic deep house —
///   tight 4-on-the-floor kick with pumping sidechain, emotional syncopated upright piano chords,
///   rolling 16th sub-bass, crisp offbeat hats, and soaring cello/violin tension swells.
/// - Black Circuit (126 BPM, F# natural minor): Trent Reznor × Joy Orbison —
///   dark pulsing analog synth bass + tense felt-piano ostinato over a skippy UK 2-step / garage pocket.
extension SatieScore {

    // MARK: - Night Drive (122 BPM RÜFÜS DU SOL × Fred again..)

    // Fred again.. emotional syncopated piano house stabs: (16th step, length in 16ths, velocity scale)
    private static let ndPianoPatterns: [[(Int, Int, Double)]] = [
        [(0, 3, 0.92), (3, 3, 0.80), (6, 4, 0.86), (10, 3, 0.82), (14, 2, 0.72)],  // classic 3-3-4-3-3 house lift
        [(0, 4, 0.90), (6, 3, 0.82), (10, 4, 0.88), (14, 2, 0.74)],                 // open breathing euphoria
        [(0, 3, 0.92), (3, 3, 0.78), (8, 3, 0.84), (11, 3, 0.80), (14, 2, 0.72)],   // driving syncopation
        [(0, 6, 0.90), (6, 4, 0.84), (12, 4, 0.82)],                                // wide Innerbloom swell
    ]

    // Rolling 16th melodic-house sub-bass lines (leaves step 0 light so kick punches cleanly!)
    private static let ndBassPatterns: [[(Int, Int, Int)]] = [
        [(2, 2, 0), (3, 1, 0), (6, 2, 0), (8, 2, 0), (10, 2, 7), (14, 2, 12)],
        [(0, 2, 0), (3, 2, 0), (6, 2, 7), (10, 2, 0), (11, 1, 0), (14, 2, 7)],
        [(2, 2, 0), (6, 2, 0), (10, 2, 0), (11, 2, 7), (14, 2, 10)],
        [(2, 2, 0), (5, 2, 0), (8, 2, 7), (10, 2, 0), (14, 2, 12)],
    ]

    // Emotional soaring upper motif (pure A natural minor: A, B, C, D, E, F, G)
    private static let ndMelodyPhrases: [[(Int, Int, Int)]] = [
        [], [], [(10, 72, 4), (14, 74, 2)], [(0, 76, 8)],                                  // C5 D5 -> E5
        [], [(6, 79, 4), (10, 76, 4)], [(0, 74, 6), (10, 72, 4)], [],                      // G5 E5 -> D5 C5
        [], [(4, 76, 4), (10, 79, 4)], [(0, 81, 6), (10, 79, 4)], [(0, 76, 8)],            // E5 G5 -> A5 G5 -> E5
        [], [(10, 74, 4), (14, 72, 2)], [(0, 71, 6), (10, 69, 4)], [],                     // D5 C5 -> B4 A4
        [(0, 76, 4), (6, 79, 4), (12, 81, 4)], [(0, 79, 6), (10, 76, 4)],                  // B: euphoric peak
        [(0, 74, 6), (10, 76, 4)], [(0, 79, 8)],
        [], [(4, 81, 4), (10, 79, 4)], [(0, 76, 6), (10, 74, 4)], [(0, 72, 8)],            // gentle glide down
        [], [(10, 71, 4), (14, 72, 2)], [(0, 76, 8)], [],                                  // B4 C5 -> E5
        [], [(6, 74, 4), (10, 72, 4)], [(0, 71, 6), (10, 69, 6)], [],                      // D5 C5 -> B4 A4
    ]

    static func nightDriveBar(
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
        let sixteenth = spb * 0.25
        let sectionSerial = barIndex / 8
        let barInSection = bar % 8
        let isBuildEnd = (barInSection == 7)
        let isBreakdown = (pass % 4 == 3 && section == 3 && barInSection < 4) || (barIndex < 2)
        let energy: Int = isBreakdown ? 0 : ((barIndex < 6 || intensity == .still) ? 1 : 2)
        let patternSeed = (sectionSerial &* 2654435761) & 0x7fffffff
        let aMinorPCs: Set<Int> = [9, 11, 0, 2, 4, 5, 7]

        // 1. TIGHT 122 BPM 4-ON-THE-FLOOR CLUB KIT
        if energy > 0 {
            // Tight 4-on-the-floor kick (drops beat 4 on bar 8 build turnaround for real house anticipation!)
            let kickSteps = (isBuildEnd && energy == 2) ? [0, 4, 8] : [0, 4, 8, 12]
            for step in kickSteps {
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: Double(step) * sixteenth,
                    midi: GrooveDrum.kick.rawValue,
                    duration: 0.24,
                    velocity: (step == 0 ? 0.96 : 0.90) * rng.between(0.95, 1.0),
                    level: 1.0,
                    pan: 0.0
                ))
            }
            // Layered crisp backbeat (rim + soft snare clap feel on beats 2 & 4)
            if energy == 2 {
                for step in [4, 12] {
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: Double(step) * sixteenth + 0.002,
                        midi: GrooveDrum.snare.rawValue,
                        duration: 0.18,
                        velocity: rng.between(0.68, 0.78),
                        level: 1.0,
                        pan: 0.04
                    ))
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: Double(step) * sixteenth + 0.005,
                        midi: GrooveDrum.rim.rawValue,
                        duration: 0.12,
                        velocity: rng.between(0.55, 0.65),
                        level: 1.0,
                        pan: -0.06
                    ))
                }
            } else {
                for step in [4, 12] {
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: Double(step) * sixteenth + 0.003,
                        midi: GrooveDrum.rim.rawValue,
                        duration: 0.14,
                        velocity: rng.between(0.62, 0.72),
                        level: 1.0,
                        pan: 0.04
                    ))
                }
            }
            // Crisp offbeat closed hi-hats + open-hat lift + subtle 16th cabasa groove
            for step in 0..<16 {
                if isBuildEnd && step >= 12 { continue }
                if step % 4 == 2 {
                    // Iconic offbeat house hat!
                    let isOpen = (energy == 2 && (step == 14 || (section == 2 && step == 6)))
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: Double(step) * sixteenth + 0.004,
                        midi: (isOpen ? GrooveDrum.openHat : GrooveDrum.tightHat).rawValue,
                        duration: isOpen ? 0.22 : 0.07,
                        velocity: (isOpen ? 0.54 : 0.78) * rng.between(0.90, 1.0),
                        level: 1.0,
                        pan: -0.26
                    ))
                } else if energy == 2 && step % 2 == 1 {
                    // Subtle swung 16th cabasa propulsion
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: Double(step) * sixteenth + 0.008,
                        midi: GrooveDrum.shaker.rawValue,
                        duration: 0.05,
                        velocity: 0.36 * rng.between(0.84, 1.0),
                        level: 1.0,
                        pan: 0.28
                    ))
                }
            }
        }

        // 2. ROLLING MELODIC HOUSE 16TH SUB-BASS
        var root = chord.root + shift
        while root < 33 { root += 12 }
        while root > 44 { root -= 12 }
        if energy == 0 {
            bells.append(ScoredBellEvent(kind: .bass, at: 0.0, midi: root, duration: barLen * 0.90, velocity: 0.65, level: 1.0, pan: 0.0))
        } else {
            let bassPat = ndBassPatterns[(patternSeed / 7) % ndBassPatterns.count]
            for (step, len, deg) in bassPat {
                var d = deg
                if !aMinorPCs.contains(((root + d - shift) % 12 + 12) % 12) { d = 7 }
                let midi = root + d
                allowed.insert(((midi % 12) + 12) % 12)
                bells.append(ScoredBellEvent(
                    kind: .bass,
                    at: Double(step) * sixteenth,
                    midi: midi,
                    duration: Double(len) * sixteenth * 0.85,
                    velocity: (step == 2 || step == 10 ? 0.88 : 0.74) * rng.between(0.92, 1.0),
                    level: 1.0,
                    pan: 0.0
                ))
            }
        }

        // 3. FRED AGAIN.. EMOTIONAL SYNCOPATED UPRIGHT PIANO CHORDS (`.comp` -> real dual-velocity piano!)
        let pianoPat = ndPianoPatterns[(patternSeed / 3) % ndPianoPatterns.count]
        var voicing = chord.held.map { ($0 < 57 ? $0 + 12 : $0) + shift }.sorted()
        if section == 2, let low = voicing.first { voicing.removeFirst(); voicing.append(low + 12) }
        for (step, len, vScale) in pianoPat {
            if energy == 0 && step > 6 { continue }
            let baseVel = (0.68 + 0.16 * cyc5) * vScale * rng.between(0.92, 1.0)
            for (n, midi) in voicing.enumerated() {
                allowed.insert(((midi % 12) + 12) % 12)
                bells.append(ScoredBellEvent(
                    kind: .comp,
                    at: Double(step) * sixteenth + Double(n) * 0.007,
                    midi: midi,
                    duration: Double(len) * sixteenth * 1.15,
                    velocity: min(0.94, baseVel * (n == voicing.count - 1 ? 1.05 : 0.90)),
                    level: 0.095,
                    pan: -0.34 + 0.24 * Double(n)
                ))
            }
        }

        // 4. PULSING ANALOG ARP GLOW (`.figure` -> warm PolyBLEP analog shimmer in B-section & Pass 1+)
        if energy == 2 && (section == 1 || section == 2) {
            for step in [0, 3, 6, 8, 11, 14] {
                let raw = chord.figure[step % chord.figure.count] + shift
                allowed.insert(((raw % 12) + 12) % 12)
                bells.append(ScoredBellEvent(
                    kind: .figure,
                    at: Double(step) * sixteenth,
                    midi: raw,
                    duration: 0.22,
                    velocity: (step % 4 == 0 ? 0.72 : 0.56) * rng.between(0.88, 1.0),
                    level: 0.064 * (0.75 + 0.25 * cyc7),
                    pan: (step % 2 == 0) ? -0.45 : 0.45
                ))
            }
        }

        // 5. EUPHORIC SINGING MELODY (`.melody` -> open piano / soft vibe)
        if barIndex >= 4 && (pass == 0 || rng.nextUnit() >= 0.22) {
            for (step, rawMidi, len) in ndMelodyPhrases[bar % ndMelodyPhrases.count] {
                guard aMinorPCs.contains(((rawMidi % 12) + 12) % 12) else { continue }
                let midi = rawMidi + shift
                allowed.insert(((midi % 12) + 12) % 12)
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: Double(step) * sixteenth + 0.006,
                    midi: midi,
                    duration: Double(len) * sixteenth * 1.35,
                    velocity: rng.between(0.76, 0.90),
                    level: 0.115 * (0.84 + 0.16 * cyc13),
                    pan: 0.22
                ))
            }
        }

        // 6. SIDECHAINED LUSH PAD + RISING CELLO / VIOLIN TENSION SWELLS
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.0,
                level: 0.022 * (0.80 + 0.20 * cyc5),
                pan: 0.0
            ))
        }
        if bar % 2 == 0 {
            let inBuild = (section == 1 || section == 2)
            let celloMidi = (chord.root + 12 > 58 ? chord.root : chord.root + 12) + shift
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: celloMidi,
                duration: barLen * 2.0 + 0.5,
                level: 0.038 * (inBuild ? 1.0 : 0.55),
                pan: -0.32
            ))
            if inBuild {
                let top = chord.held.last ?? (chord.root + 24)
                let highMidi = (top >= 67 ? top : top + 12) + shift
                sustained.append(ScoredSustainEvent(
                    kind: .strings,
                    at: 0.0,
                    midi: highMidi,
                    duration: barLen * 2.0 + 0.6,
                    level: 0.044 * (0.78 + 0.22 * cyc11),
                    pan: 0.34
                ))
            }
        }
    }

    // MARK: - Black Circuit (126 BPM Trent Reznor × Joy Orbison UK 2-Step / Dark Pulse)

    // Joy Orbison syncopated UK 2-step / garage kick pairs (NOT 4-on-the-floor!)
    private static let bcKickPatterns: [([Int], [Int])] = [
        ([0, 10],     [0, 6, 10]),
        ([0, 3, 10],  [0, 10, 14]),
        ([0, 6, 10],  [0, 3, 10]),
        ([0, 10],     [0, 7, 10]),
    ]

    static func blackCircuitBar(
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
        let sixteenth = spb * 0.25
        let ukgSwing = 0.12 * sixteenth // Crisp 56% UK garage shuffle on odd 16ths!
        func stepTime(_ s: Int) -> Double { Double(s) * sixteenth + (s % 2 == 1 ? ukgSwing : 0.0) }

        let sectionSerial = barIndex / 8
        let barInSection = bar % 8
        let isResetBar = (barInSection == 7)
        let isBreakdown = (pass % 4 == 3 && section == 3 && barInSection < 4)
        let energy: Int = isBreakdown ? 0 : ((barIndex < 4 || intensity == .still) ? 1 : 2)
        let patternSeed = (sectionSerial &* 2654435761) & 0x7fffffff
        let fSharpMinorPCs: Set<Int> = [6, 8, 9, 11, 1, 2, 4]

        // 1. JOY ORBISON SKIPPY UK 2-STEP / GARAGE KIT
        if energy > 0 {
            let kickPair = bcKickPatterns[patternSeed % bcKickPatterns.count]
            let kicks = (bar % 2 == 0) ? kickPair.0 : kickPair.1
            for step in kicks {
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: stepTime(step),
                    midi: GrooveDrum.kick.rawValue,
                    duration: 0.22,
                    velocity: (step == 0 ? 0.96 : 0.80) * rng.between(0.93, 1.0),
                    level: 1.0,
                    pan: 0.0
                ))
            }
            // Tight snare + rim on beats 2 & 4 + skippy UKG syncopated ghost rims on steps 7 & 15!
            for step in [4, 12] {
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: stepTime(step) + 0.004,
                    midi: (energy == 2 ? GrooveDrum.snare : GrooveDrum.rim).rawValue,
                    duration: 0.16,
                    velocity: rng.between(0.74, 0.84),
                    level: 1.0,
                    pan: 0.06
                ))
            }
            if energy == 2 {
                for step in [7, 15] where rng.nextUnit() < (step == 7 ? 0.72 : 0.55) {
                    bells.append(ScoredBellEvent(
                        kind: .drum,
                        at: stepTime(step) + 0.005,
                        midi: GrooveDrum.rim.rawValue,
                        duration: 0.11,
                        velocity: rng.between(0.36, 0.52),
                        level: 1.0,
                        pan: step == 7 ? 0.24 : -0.22
                    ))
                }
            }
            // Skippy UKG swung hi-hat shuffle (signature 2-step skip: steps 0, 2, 3, 6, 8, 10, 11, 14)
            let hatSteps = (energy == 2) ? [0, 2, 3, 6, 8, 10, 11, 14] : [0, 2, 6, 8, 10, 14]
            for step in hatSteps {
                if isResetBar && step >= 10 { continue }
                let isOpen = (energy == 2 && step == 14 && (barInSection == 3 || barInSection == 7))
                let kind: GrooveDrum = isOpen ? .openHat : (step % 2 == 1 ? .shaker : .tightHat)
                bells.append(ScoredBellEvent(
                    kind: .drum,
                    at: stepTime(step),
                    midi: kind.rawValue,
                    duration: isOpen ? 0.20 : 0.06,
                    velocity: (step % 4 == 2 ? 0.76 : 0.48) * rng.between(0.88, 1.0),
                    level: 1.0,
                    pan: step % 2 == 0 ? -0.30 : 0.26
                ))
            }
        }

        // 2. TRENT REZNOR ('THE SOCIAL NETWORK') DRIVING DARK PULSING ANALOG BASS (8th-note motor!)
        var root = chord.root + shift
        while root < 33 { root += 12 }
        while root > 44 { root -= 12 }
        let pulseSteps = (energy == 0) ? [0, 8] : [0, 2, 4, 6, 8, 10, 12, 14]
        for (idx, step) in pulseSteps.enumerated() {
            // Subtle octave/fifth Reznor dark tension on step 6 & 14
            var deg = 0
            if energy == 2 && (step == 6 || step == 14) { deg = (bar % 2 == 0) ? 7 : 12 }
            if !fSharpMinorPCs.contains(((root + deg - shift) % 12 + 12) % 12) { deg = 0 }
            let midi = root + deg
            allowed.insert(((midi % 12) + 12) % 12)
            let vel = (idx % 2 == 0 ? 0.86 : 0.68) * rng.between(0.92, 1.0)
            // Deep sub punch on bass + gritty dark analog motor pulse on `.figure`
            if step == 0 || step == 6 || step == 10 || energy == 0 {
                bells.append(ScoredBellEvent(
                    kind: .bass,
                    at: stepTime(step),
                    midi: midi,
                    duration: 2.0 * sixteenth * 0.88,
                    velocity: vel,
                    level: 1.0,
                    pan: 0.0
                ))
            }
            bells.append(ScoredBellEvent(
                kind: .figure,
                at: stepTime(step),
                midi: midi + 12, // dark low-mid analog growl (F#2..F#3 register)
                duration: 0.19,
                velocity: vel * (0.72 + 0.28 * cyc5),
                level: 0.095 * (0.80 + 0.20 * cyc7),
                pan: (idx % 2 == 0) ? -0.18 : 0.18
            ))
        }

        // 3. TENSE REZNOR FELT-PIANO OSTINATO (`.comp` -> dark felt piano repeating hypnotic 3-against-4 cell!)
        let ostinatoSteps = (section == 0 || section == 3) ? [0, 6, 12] : [0, 3, 6, 9, 12]
        for (k, step) in ostinatoSteps.enumerated() {
            if pass > 0 && rng.nextUnit() < 0.16 { continue }
            let raw = chord.figure[(k + (bar % 2)) % min(5, chord.figure.count)] + shift
            allowed.insert(((raw % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .comp,
                at: stepTime(step) + 0.005,
                midi: raw,
                duration: 0.55,
                velocity: (k == 0 ? 0.78 : 0.62) * rng.between(0.90, 1.0),
                level: 0.115 * (0.82 + 0.18 * cyc13),
                pan: (k % 2 == 0) ? -0.34 : 0.34
            ))
        }

        // 4. SPARSE HAUNTING UPPER PIANO / HARP COUNTER-NOTE ON PHRASE TURNS (`.melody`)
        if bar % 2 == 1 && !isResetBar {
            let top = (chord.held.last ?? 68) + 12 + shift
            let safeTop = top > 80 ? top - 12 : top
            allowed.insert(((safeTop % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .melody,
                at: stepTime(10),
                midi: safeTop,
                duration: 1.2,
                velocity: 0.68,
                level: 0.092 * (0.80 + 0.20 * cyc11),
                pan: 0.38
            ))
        }

        // 5. SHADOWY DARK PAD + LOW CELLO / VIOLIN TENSION
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.0,
                level: 0.017 * (0.82 + 0.18 * cyc5),
                pan: 0.0
            ))
        }
        if bar % 2 == 0 {
            let celloMidi = (chord.root + 12 > 58 ? chord.root : chord.root + 12) + shift
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: celloMidi,
                duration: barLen * 2.0 + 0.5,
                level: 0.042,
                pan: -0.30
            ))
            if section == 1 || section == 2 {
                let highMidi = (chord.held.last ?? 68) + shift
                sustained.append(ScoredSustainEvent(
                    kind: .strings,
                    at: 0.0,
                    midi: highMidi,
                    duration: barLen * 2.0 + 0.6,
                    level: 0.036 * (0.75 + 0.25 * cyc11),
                    pan: 0.32
                ))
            }
        }
    }
}

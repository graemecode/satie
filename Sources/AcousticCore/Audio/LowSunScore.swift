import Foundation

/// Low Sun: the groove world's bar composer.
///
/// Rules (from the research brief):
/// - 88 BPM, 16th swing at 58% (MPC-style), applied as swing, never random jitter.
/// - Each instrument keeps a fixed micro-offset (snare and keys sit late), plus a slow
///   pink-ish drift shared by the whole band, so the feel is consistent rather than noisy.
/// - Something changes every 8 bars (drum and comp pattern), harmony moves every 2–16 bars.
/// - Energy arc of four 32-bar passes (~5.8 min); a beatless 16-bar breakdown every 12 passes (~17 min).
/// - Hats drop out in the second half of every 8th bar to reset attention.
/// - No voice-like sounds; one sparse, hook-free electric-piano motif at most.
extension SatieScore {
    // 16th-step hat accents: dancing push-pull contour (strong quarter/8th anchor, quiet ghost 16ths)
    private static let hatAccent: [Double] = [0.90, 0.34, 0.72, 0.40, 0.94, 0.30, 0.70, 0.38, 0.88, 0.32, 0.72, 0.42, 0.96, 0.34, 0.74, 0.44]

    // Kick patterns (16th steps): bar A (primary) and bar B (call-and-response 2-bar phrasing)
    private static let kickPatterns: [([Int], [Int])] = [
        ([0, 10],         [0, 7, 10]),
        ([0, 7, 10],      [0, 10, 14]),
        ([0, 6, 10],      [0, 3, 10, 15]),
        ([0, 3, 10],      [0, 10]),
    ]
    // Electric-piano comp rhythms: (step, length in 16ths, velocity scale)
    private static let compPatterns: [[(Int, Int, Double)]] = [
        [(0, 8, 0.96), (10, 5, 0.80)],
        [(0, 6, 0.94), (6, 3, 0.68), (10, 5, 0.84)],
        [(2, 5, 0.88), (10, 6, 0.84)],
        [(0, 9, 0.96), (14, 2, 0.70)],
    ]
    // Melodic Dorian bass patterns: (step, length in 16ths, semitone offset from root; chord-snapped to D Dorian)
    private static let bassPatterns: [[(Int, Int, Int)]] = [
        [(0, 5, 0), (6, 2, 0), (10, 3, 7), (14, 2, 10)],
        [(0, 3, 0), (3, 2, 12), (8, 4, 0), (12, 2, 7), (14, 2, 9)],
        [(0, 6, 0), (7, 2, 3), (10, 4, 7), (14, 2, 12)],
        [(0, 4, 0), (5, 2, 5), (8, 3, 7), (11, 3, 10), (14, 2, 7)],
    ]

    // Soulful Roy Ayers / Mulatu-style D-Dorian call-and-response vibraphone phrases (bar-indexed across 32-bar form).
    // Each entry: (16th step, MIDI note strictly in D Dorian [D, E, F, G, A, B, C], length in 16ths).
    // Generous rests keep it hypnotic furniture music rather than a busy lead.
    private static let lowSunLeadPhrases: [[(Int, Int, Int)]] = [
        [], [], [(10, 69, 4), (14, 72, 2)], [(0, 74, 8)],                                  // A: A4 C5 -> D5
        [], [(6, 76, 4), (10, 74, 4)], [(0, 72, 6), (10, 69, 4)], [],                      // E5 D5 -> C5 A4
        [], [(4, 72, 4), (10, 76, 4)], [(0, 74, 6), (8, 72, 4)], [(0, 69, 8)],             // C5 E5 -> D5 C5 -> A4
        [], [(10, 67, 4), (14, 69, 2)], [(0, 71, 6), (10, 69, 4)], [],                     // G4 A4 -> B4(Dorian 6!) A4
        [], [(2, 74, 4), (8, 76, 4), (12, 79, 4)], [(0, 76, 6), (10, 74, 4)], [],          // B: D5 E5 G5 -> E5 D5
        [(4, 72, 4), (10, 74, 4)], [(0, 76, 8)], [(6, 74, 4), (10, 71, 6)], [],            // C5 D5 -> E5 -> D5 B4
        [], [(4, 76, 4), (10, 74, 4)], [(0, 72, 6), (8, 69, 4)], [(0, 67, 8)],             // E5 D5 -> C5 A4 -> G4
        [], [(10, 69, 4), (14, 71, 2)], [(0, 69, 8)], [],                                  // A4 B4 -> A4 settle
    ]

    /// 0 = beatless, 1 = light, 2 = full
    static func lowSunEnergy(barIndex: Int, intensity: SoundIntensity) -> Int {
        let pass = barIndex / barsPerForm
        let section = (barIndex % barsPerForm) / 8
        let arcPass = pass % 4
        var energy: Int
        if barIndex < 8 {
            energy = barIndex < 4 ? 0 : 1 // intro: keys and bass first, then a light kit
        } else if pass % 12 == 11 && section >= 2 {
            energy = 0 // beatless breakdown, 16 bars every ~17 minutes
        } else if arcPass == 0 || (arcPass == 3 && section == 3) {
            energy = 1
        } else {
            energy = 2
        }
        if intensity == .still { energy = min(energy, 1) }
        return energy
    }

    static func lowSunBar(
        barIndex: Int,
        bar: Int,
        pass: Int,
        section: Int,
        spb: Double,
        barLen: Double,
        chord: ChordDef,
        shift: Int,
        glints: [Int],
        intensity: SoundIntensity,
        cyc5: Double,
        cyc7: Double,
        cyc13: Double,
        rng: inout SeededRNG,
        bells: inout [ScoredBellEvent]
    ) {
        let sixteenth = spb * 0.25
        let swing = 0.16 * sixteenth // 58% swing: off-16ths land 16% of a 16th late
        func stepTime(_ step: Int) -> Double { Double(step) * sixteenth + (step % 2 == 1 ? swing : 0) }

        // Shared slow drift (about ±4 ms), so the band breathes together.
        let drift = 0.004 * sin(Double(barIndex) * 0.37 + 0.6 * sin(Double(barIndex) * 0.11))
        let snareLate = 0.012
        let keysLate = 0.009
        let bassLate = 0.005

        // Energy: 0 = beatless, 1 = light, 2 = full
        let sectionSerial = barIndex / 8
        let energy = lowSunEnergy(barIndex: barIndex, intensity: intensity)

        let patternSeed = (sectionSerial &* 2654435761) & 0x7fffffff
        let kickPair = kickPatterns[patternSeed % kickPatterns.count]
        let kick = (bar % 2 == 0) ? kickPair.0 : kickPair.1
        let comp = compPatterns[(patternSeed / 7) % compPatterns.count]
        let bassPattern = bassPatterns[(patternSeed / 31) % bassPatterns.count]
        let barInSection = bar % 8
        let isResetBar = barInSection == 7
        let isTurnaroundBar = (barInSection == 3 || barInSection == 7)
        let lastBarOfChord = bar % 2 == 1

        // Drums
        if energy > 0 {
            for step in kick {
                let v = step == 0 ? 0.92 : (step >= 14 ? 0.56 : 0.72)
                bells.append(ScoredBellEvent(kind: .drum, at: max(0, stepTime(step) + drift), midi: GrooveDrum.kick.rawValue,
                                             duration: 0.25, velocity: v * rng.between(0.92, 1.0), level: 1.0, pan: 0))
            }
            let backbeat: GrooveDrum = energy == 2 ? .snare : .rim
            for step in [4, 12] {
                bells.append(ScoredBellEvent(kind: .drum, at: stepTime(step) + snareLate + drift, midi: backbeat.rawValue,
                                             duration: 0.18, velocity: rng.between(0.76, 0.88), level: 1.0, pan: 0.06))
            }
            if energy == 2 {
                // Ghost notes before the backbeat + gentle 4-bar turnaround lift
                for step in [3, 11, 15] where rng.nextUnit() < (step == 15 ? (isTurnaroundBar ? 0.65 : 0.22) : 0.42) {
                    bells.append(ScoredBellEvent(kind: .drum, at: stepTime(step) + snareLate + drift, midi: GrooveDrum.ghostSnare.rawValue,
                                                 duration: 0.11, velocity: rng.between(0.18, 0.30), level: 1.0, pan: 0.08))
                }
            }
            // Hats & percussion: real silky closed hi-hat on steady 8ths + warm cabasa on swung 16ths
            let hatSteps = energy == 2 ? Array(0..<16) : [0, 2, 4, 6, 8, 10, 12, 14]
            for step in hatSteps {
                if isResetBar && step >= 8 { continue }
                let accent = hatAccent[step]
                let v = accent * rng.between(0.84, 1.0) * (energy == 2 ? 0.78 : 0.68)
                let kind: GrooveDrum
                if energy == 2 {
                    kind = (step % 2 == 0) ? .tightHat : .shaker
                } else {
                    kind = (step % 4 == 0) ? .tightHat : .shaker
                }
                bells.append(ScoredBellEvent(kind: .drum, at: stepTime(step) + drift, midi: kind.rawValue,
                                             duration: 0.06, velocity: v, level: 1.0,
                                             pan: kind == .tightHat ? -0.34 : -0.18))
            }
            if energy == 2 && isTurnaroundBar && !isResetBar {
                bells.append(ScoredBellEvent(kind: .drum, at: stepTime(14) + drift, midi: GrooveDrum.openHat.rawValue,
                                             duration: 0.35, velocity: 0.56, level: 1.0, pan: -0.34))
            }
        }

        // Bass: enters after the first four bars; long roots in the breakdown
        if barIndex >= 2 {
            var root = chord.root + shift
            while root < 33 { root += 12 }
            while root > 44 { root -= 12 }
            if energy == 0 {
                bells.append(ScoredBellEvent(kind: .bass, at: bassLate, midi: root, duration: barLen * 0.9,
                                             velocity: 0.62, level: 1.0, pan: 0))
            } else {
                for (step, len, degree) in bassPattern {
                    // On the chord's second bar, the last note leans toward the next harmony
                    var deg = degree
                    if lastBarOfChord && step >= 13 { deg = (barIndex / 2) % 2 == 0 ? 7 : 10 }
                    if energy == 1 && step % 2 == 1 { continue } // simpler line when light
                    // Stay in D Dorian: a flat seventh that leaves the mode (over F and C) becomes the fifth
                    let dorian: Set<Int> = [2, 4, 5, 7, 9, 11, 0]
                    if !dorian.contains(((root + deg - shift) % 12 + 12) % 12) { deg = 7 }
                    let midi = root + deg
                    bells.append(ScoredBellEvent(kind: .bass, at: stepTime(step) + bassLate + drift, midi: midi,
                                                 duration: Double(len) * sixteenth * 0.82,
                                                 velocity: (step == 0 ? 0.9 : 0.74) * rng.between(0.9, 1.0), level: 1.0, pan: 0))
                }
            }
        }

        // Electric piano comping: lush rootless voicings with 2-bar call-and-response and human 10ms roll
        var voicing = chord.held.map { ($0 < 58 ? $0 + 12 : $0) + shift }.sorted()
        if (sectionSerial % 3) == 1, let top = voicing.last { voicing.removeLast(); voicing.insert(top - 12, at: 0) }
        if (sectionSerial % 3) == 2, let low = voicing.first { voicing.removeFirst(); voicing.append(low + 12) }
        let compRhythm: [(Int, Int, Double)] = (energy == 0)
            ? [(0, 14, 0.78)]
            : (lastBarOfChord ? [(0, 7, 0.88), (10, 5, 0.76)] : comp)
        for (hitIdx, hit) in compRhythm.enumerated() {
            let (step, len, vScale) = hit
            let vel = 0.64 * vScale * rng.between(0.9, 1.0) * (energy == 0 ? 0.85 : 1.0)
            for (n, midi) in voicing.enumerated() {
                // Organic human hand roll (10ms spread low-to-high) across a warm stereo keyboard image
                let at = stepTime(step) + keysLate + drift + Double(n) * 0.010
                bells.append(ScoredBellEvent(kind: .comp, at: max(0, at), midi: midi,
                                             duration: Double(len) * sixteenth * 0.95,
                                             velocity: vel * (n == voicing.count - 1 ? 1.0 : 0.92), level: 1.0,
                                             pan: -0.44 + 0.28 * Double(n) + (hitIdx % 2 == 0 ? -0.04 : 0.06)))
            }
        }

        // Kalimba-like harp ostinato on a 5-bar cycle, panned gently right to balance the shaker
        if energy >= 1 && (barIndex % 5) < 3 && !isResetBar {
            let tones = [chord.figure[2], chord.figure[3], chord.figure[4], chord.figure[3]].map { $0 + 12 + shift }
            for (k, step) in [0, 3, 6, 9].enumerated() {
                bells.append(ScoredBellEvent(kind: .glint, at: stepTime(step) + keysLate + drift, midi: tones[k],
                                             duration: 0.55, velocity: 0.45, level: 0.028 * (0.7 + 0.3 * cyc7),
                                             pan: k % 2 == 0 ? 0.28 : 0.48))
            }
        }

        // Soulful Roy Ayers-style D-Dorian vibraphone call-and-response phrases (always strictly in D Dorian)
        let phraseActive = (barIndex >= 4) && (pass == 0 || pass % 3 != 2 || ((bar / 4 + pass) % 2 == 0))
        if phraseActive && (pass == 0 || rng.nextUnit() >= 0.18) {
            let phrase = lowSunLeadPhrases[bar % lowSunLeadPhrases.count]
            let dorian: Set<Int> = [2, 4, 5, 7, 9, 11, 0]
            // The phrase is fixed but the harmony under it moves (the oracle reorders chords on later passes),
            // so any note that isn't a tone of this bar's chord moves to the nearest one (e.g. never B over Fmaj9)
            let chordPCs = Set((chord.figure + chord.held).map { (($0 % 12) + 12) % 12 })
            for (step, rawMidi, len) in phrase {
                var m = rawMidi
                // On Pass 1+ occasionally lift a low phrase note cleanly within Dorian register
                if pass > 0 && m <= 71 && rng.nextUnit() < 0.12 { m += 12 }
                guard dorian.contains(((m % 12) + 12) % 12) else { continue }
                if !chordPCs.contains(((m % 12) + 12) % 12) {
                    for d in [-1, 1, -2, 2, -3, 3] where chordPCs.contains((((m + d) % 12) + 12) % 12) { m += d; break }
                }
                let midi = m + shift
                bells.append(ScoredBellEvent(kind: .melody, at: stepTime(step) + keysLate + drift + 0.008,
                                             midi: midi, duration: Double(len) * sixteenth * 1.15,
                                             velocity: rng.between(0.62, 0.80),
                                             level: 0.088 * (0.82 + 0.18 * cyc13),
                                             pan: 0.32))
            }
        }

        // Random off-grid high glints removed (the rhythmic harp ostinato above provides organic shimmer on the beat).
    }
}

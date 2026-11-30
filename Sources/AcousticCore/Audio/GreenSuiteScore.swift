import Foundation

/// Hiroshi Yoshimura 'GREEN' (1986) inspired kankyō ongaku miniatures for the FOCUS suite:
/// - Creek (84 BPM, G Major / C Lydian): bubbling rosewood marimba water-drop ostinatos,
///   soft vibraphone chord petals, concert harp sunlight crests, and whisper-soft solo flute.
/// - Moss Garden (66 BPM, D Major / G Lydian): serene slow-breathing glassy electric-bell chords,
///   velvet felt-piano replies, bowed crystal wine glasses, and warm chalumeau clarinet horizon.
extension SatieScore {

    // MARK: - Creek (84 BPM, G Major / C Lydian — sunlit marimba water motion)

    // Playful, bubbling Yoshimura 'Creek'/'Feel' 8th-note marimba cells (indices into chord.figure)
    // Leaves subtle asymmetric breathing gaps so the water ripples organically rather than mechanically.
    private static let creekCells: [[(Double, Int, Double)]] = [
        [(0.0, 0, 0.84), (0.5, 2, 0.72), (1.0, 4, 0.90), (1.5, 3, 0.68), (2.5, 2, 0.82), (3.0, 4, 0.76), (3.5, 1, 0.66)],
        [(0.0, 1, 0.80), (0.5, 3, 0.74), (1.0, 4, 0.88), (2.0, 2, 0.84), (2.5, 5, 0.72), (3.0, 3, 0.78)],
        [(0.0, 0, 0.86), (0.5, 2, 0.70), (1.5, 4, 0.92), (2.0, 3, 0.74), (2.5, 1, 0.68), (3.0, 2, 0.80), (3.5, 4, 0.72)],
        [(0.0, 2, 0.82), (1.0, 4, 0.88), (1.5, 3, 0.72), (2.0, 1, 0.76), (3.0, 2, 0.80)],
    ]

    // Sparse sunlit flute/harp breeze answers (pure G major / C Lydian: G, A, B, C, D, E, F#)
    private static let creekBreezePhrases: [[(Double, Int, Double)]] = [
        [], [], [(2.0, 76, 2.0)], [(0.0, 74, 3.2)],                                        // A: E5 -> D5
        [], [(1.5, 79, 2.0)], [(0.0, 76, 2.8), (3.0, 74, 1.0)], [],                        // G5 -> E5 D5
        [], [(2.0, 71, 2.0)], [(0.0, 74, 2.5), (2.5, 76, 1.5)], [(0.0, 79, 3.5)],          // A': B4 -> D5 E5 -> G5
        [], [(1.5, 78, 2.0)], [(0.0, 76, 3.0)], [],                                        // F#5(Lydian glow!) -> E5
        [(1.0, 79, 2.2)], [(0.0, 81, 3.0)], [(1.5, 79, 2.0)], [(0.0, 76, 3.5)],            // B: G5 -> A5 -> G5 -> E5
        [], [(1.0, 74, 2.0), (3.0, 76, 1.0)], [(0.0, 79, 3.2)], [],                        // D5 E5 -> G5
        [], [(2.0, 76, 2.0)], [(0.0, 74, 3.0)], [(0.0, 71, 3.5)],                          // A'': E5 -> D5 -> B4
        [], [(2.0, 74, 2.0)], [(0.0, 71, 3.8)], [],                                        // D5 -> B4 home
    ]

    static func creekBar(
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
        maSilenceWindow: Bool,
        rng: inout SeededRNG,
        allowed: inout Set<Int>,
        bells: inout [ScoredBellEvent],
        sustained: inout [ScoredSustainEvent]
    ) {
        let gMajPCs: Set<Int> = [7, 9, 11, 0, 2, 4, 6]
        let extraSparse = (intensity == .still)
        let isPhraseEnd = (bar % 8 == 7)
        let dyn: Double = (section == 0) ? 0.78 : (section == 2 ? 0.96 : (section == 3 ? 0.76 : 0.88))

        // 1. BUBBLING ROSEWOOD MARIMBA WATER-DROP OSTINATO (`.figure` -> CC0 Wooden Marimba!)
        let cell = creekCells[(bar / 2 + pass) % creekCells.count]
        for (idx, (beat, figIdx, vScale)) in cell.enumerated() {
            if maSilenceWindow && idx >= 3 { continue }
            if extraSparse && idx % 2 == 1 { continue }
            if isPhraseEnd && beat >= 3.0 { continue }
            if pass > 0 && rng.nextUnit() < 0.14 { continue }
            let raw = chord.figure[figIdx % chord.figure.count]
            let midi = raw + shift
            allowed.insert(((midi % 12) + 12) % 12)
            let vel = vScale * dyn * rng.between(0.88, 1.0)
            // Gentle human ripple micro-timing + playful stereo water pans
            bells.append(ScoredBellEvent(
                kind: .figure,
                at: max(0.0, beat * spb + rng.between(-0.003, 0.008)),
                midi: midi,
                duration: 0.78 * spb,
                velocity: vel,
                level: 0.165 * vel * (0.86 + 0.14 * cyc5),
                pan: -0.52 + 0.34 * Double(idx % 4)
            ))
        }

        // 2. SOFT VIBRAPHONE SUNLIT CHORD PETALS (`.comp` -> CC0 Soft-Mallet Vibraphone!)
        // Gently rolled 2–3 note chord bloom on beat 1 of chord changes (every 2 bars or section pillar)
        if bar % 2 == 0 || section == 2 {
            let petals = Array(chord.held.prefix(3))
            for (i, raw) in petals.enumerated() {
                let midi = raw + shift
                allowed.insert(((midi % 12) + 12) % 12)
                let vel = (0.58 + 0.08 * Double(i)) * dyn * rng.between(0.92, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .comp,
                    at: Double(i) * 0.042 + 0.010,
                    midi: midi,
                    duration: 3.4 * spb,
                    velocity: vel,
                    level: 0.115 * vel,
                    pan: -0.36 + 0.36 * Double(i)
                ))
            }
        }

        // 3. CONCERT HARP SUNLIGHT DROPLETS ON PHRASE CRESTS (`.glint` -> CC0 Concert Harp)
        if !maSilenceWindow && (bar % 4 == 0 || (section == 2 && bar % 2 == 1)) {
            let m = min(79, chord.figure[4] + shift)
            allowed.insert(((m % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .glint,
                at: 2.0 * spb + rng.between(0.0, 0.015),
                midi: m,
                duration: 2.4 * spb,
                velocity: 0.60 * dyn,
                level: 0.082 * dyn * (0.85 + 0.15 * cyc7),
                pan: 0.36
            ))
        }

        // 4. WHISPER-SOFT SOLO FLUTE BREEZE (`.melody` -> CC0 Solo Flute expvib!)
        if !maSilenceWindow && (pass == 0 || rng.nextUnit() >= 0.22) {
            for (beat, rawMidi, beats) in creekBreezePhrases[bar % creekBreezePhrases.count] {
                guard gMajPCs.contains(((rawMidi % 12) + 12) % 12) else { continue }
                let midi = rawMidi + shift
                allowed.insert(((midi % 12) + 12) % 12)
                let vel = (0.58 + 0.20 * dyn) * rng.between(0.92, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: beat * spb + 0.016,
                    midi: midi,
                    duration: beats * spb,
                    velocity: vel,
                    level: 0.105 * vel * (0.86 + 0.14 * cyc13),
                    pan: 0.32
                ))
            }
        }

        // 5. TRANSPARENT WARM BASS + WHISPER LYDIAN PAD + LIGHT CELLO HORIZON
        // Kept airy and sunlit so the rosewood marimba water-drops sparkle in the foreground!
        if bar % 2 == 0 {
            sustained.append(ScoredSustainEvent(
                kind: .bass,
                at: 0.0,
                midi: chord.root + shift,
                duration: barLen * 2.0 + 0.4,
                level: 0.052 * dyn,
                pan: 0.0
            ))
            let celloMidi = (chord.root + 12 > 58 ? chord.root : chord.root + 12) + shift
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: celloMidi,
                duration: barLen * 2.0 + 0.6,
                level: 0.014 * dyn,
                pan: -0.32
            ))
        }
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.1,
                level: 0.006 * dyn * (0.84 + 0.16 * cyc11),
                pan: 0.0
            ))
        }
    }

    // MARK: - Moss Garden (66 BPM, D Major / G Lydian — Yoshimura 'Green' / 'Sleep' glassy stillness)

    // Serene 2-note felt-piano responses (pure D major / G Lydian: D, E, F#, G, A, B, C#)
    private static let mossResponses: [[(Double, Int, Double)]] = [
        [], [(2.0, 73, 2.0)], [], [(1.5, 71, 2.5)],                                        // A: C#5 -> B4
        [], [(2.0, 74, 2.0)], [(0.0, 73, 3.0)], [],                                        // D5 -> C#5
        [], [(1.5, 76, 2.2)], [(0.0, 78, 3.0)], [(1.5, 76, 2.5)],                          // A': E5 -> F#5 -> E5
        [], [(2.0, 73, 2.0)], [(0.0, 74, 3.5)], [],                                        // C#5 -> D5
        [(1.0, 78, 2.5)], [(0.0, 79, 3.0)], [(1.5, 78, 2.2)], [(0.0, 76, 3.5)],            // B: F#5 -> G5 -> F#5 -> E5
        [], [(2.0, 74, 2.0)], [(0.0, 73, 3.2)], [],                                        // D5 -> C#5
        [], [(1.5, 71, 2.5)], [(0.0, 69, 3.5)], [],                                        // A'': B4 -> A4
        [], [(2.0, 73, 2.0)], [(0.0, 74, 3.8)], [],                                        // C#5 -> D5 home
    ]

    static func mossGardenBar(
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
        maSilenceWindow: Bool,
        rng: inout SeededRNG,
        allowed: inout Set<Int>,
        bells: inout [ScoredBellEvent],
        sustained: inout [ScoredSustainEvent]
    ) {
        let dMajPCs: Set<Int> = [2, 4, 6, 7, 9, 11, 1]
        let dyn: Double = (section == 0 || section == 3) ? 0.74 : (section == 2 ? 0.94 : 0.84)

        // 1. GLASSY YOSHIMURA ELECTRIC-BELL CHORD SWELLS (`.comp` -> soft low-velocity Suitcase Rhodes tine!)
        // Slow, wide, liquid bell-chord breathing on bar downbeats (iconic 'GREEN' Yamaha DX7 / Rhodes shimmer!)
        if bar % 2 == 0 {
            let voicing = chord.held.sorted()
            for (i, raw) in voicing.enumerated() {
                let midi = raw + shift
                allowed.insert(((midi % 12) + 12) % 12)
                let vel = (0.36 + 0.05 * Double(i)) * dyn * rng.between(0.92, 1.0) // soft velocity = pure bell, zero bark!
                bells.append(ScoredBellEvent(
                    kind: .comp,
                    at: Double(i) * 0.048,
                    midi: midi,
                    duration: barLen * 1.85,
                    velocity: vel,
                    level: 0.92,
                    pan: -0.42 + 0.28 * Double(i)
                ))
            }
        } else if !maSilenceWindow {
            // Subtle off-bar single glassy harmonic echo on beat 2.5
            let raw = chord.figure[4] + shift
            allowed.insert(((raw % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .comp,
                at: 2.5 * spb,
                midi: raw,
                duration: 2.2 * spb,
                velocity: 0.34 * dyn,
                level: 0.75,
                pan: 0.30
            ))
        }

        // 2. TENDER VELVET FELT-PIANO REPLIES (`.melody` -> Felt Upright Piano)
        if !maSilenceWindow && (pass == 0 || rng.nextUnit() >= 0.18) {
            for (beat, rawMidi, beats) in mossResponses[bar % mossResponses.count] {
                guard dMajPCs.contains(((rawMidi % 12) + 12) % 12) else { continue }
                let midi = rawMidi + shift
                allowed.insert(((midi % 12) + 12) % 12)
                let vel = (0.58 + 0.18 * dyn) * rng.between(0.90, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: beat * spb + rng.between(0.005, 0.018),
                    midi: midi,
                    duration: beats * spb * 1.2,
                    velocity: vel,
                    level: 0.145 * vel * (0.86 + 0.14 * cyc13),
                    pan: -0.18
                ))
            }
        }

        // 3. BOWED CRYSTAL WINE GLASS HALO ON SECTION TURNS (`.glint` -> CC0 Friction Wine Glasses!)
        if bar % 4 == 0 && !maSilenceWindow {
            let m = min(74, chord.figure[3] + shift)
            allowed.insert(((m % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .glint,
                at: 0.5 * spb,
                midi: m,
                duration: barLen * 1.6,
                velocity: 0.54 * dyn,
                level: 0.072 * dyn * (0.82 + 0.18 * cyc7),
                pan: 0.36
            ))
        }

        // 4. WARM CHALUMEAU CLARINET HORIZON TONES (`.bass` bell -> CC0 Solo Clarinet in A' & B)
        if (section == 1 || section == 2) && bar % 4 == 2 && !maSilenceWindow {
            var clMidi = (chord.held.first ?? 57) + shift
            while clMidi < 50 { clMidi += 12 }
            while clMidi > 64 { clMidi -= 12 }
            allowed.insert(((clMidi % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .bass,
                at: 1.0 * spb,
                midi: clMidi,
                duration: 3.2 * spb,
                velocity: 0.56 * dyn,
                level: 0.095 * dyn * (0.86 + 0.14 * cyc5),
                pan: -0.32
            ))
        }

        // 5. WARM BASS + WIDE BREATHING PAD + CELLO/VIOLIN HORIZON
        if bar % 2 == 0 {
            sustained.append(ScoredSustainEvent(
                kind: .bass,
                at: 0.0,
                midi: chord.root + shift,
                duration: barLen * 2.0 + 0.5,
                level: 0.088 * dyn,
                pan: 0.0
            ))
            let celloMidi = (chord.root + 12 > 58 ? chord.root : chord.root + 12) + shift
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: celloMidi,
                duration: barLen * 2.0 + 0.7,
                level: 0.036 * dyn,
                pan: -0.28
            ))
            if section == 2 {
                let top = chord.held.last ?? (chord.root + 24)
                let highMidi = (top >= 66 ? top : top + 12) + shift
                sustained.append(ScoredSustainEvent(
                    kind: .strings,
                    at: 0.0,
                    midi: highMidi,
                    duration: barLen * 2.0 + 0.8,
                    level: 0.032 * dyn * (0.80 + 0.20 * cyc11),
                    pan: 0.30
                ))
            }
        }
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.3,
                level: 0.013 * dyn,
                pan: 0.0
            ))
        }
    }
}

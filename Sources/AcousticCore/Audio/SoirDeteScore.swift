import Foundation

/// Soir d'Été: dedicated Impressionist chamber composer (Eb Major / Ab Lydian, 62 BPM).
///
/// Built to breathe like a live Parisian chamber recording rather than an 8th-note loop:
/// - Four distinct textural acts across the 32-bar form:
///   * A  (bars  0–7,  Crépuscule, pp): rolled felt-piano chords, generous Debussy silence, warm cello roots
///   * A' (bars  8–15, Reflets dans l'eau, mp): undulating 6-note water-wave ripples, cantabile piano melody,
///     and velvet chalumeau Clarinet counter-tones beneath the harmony
///   * B  (bars 16–23, Jardin Féerique, mf): sweeping French Concert Harp arpeggios, Violin Section + Solo Violin
///     bloom, and breathy Debussy Solo Flute answering the piano in poetic call-and-response
///   * A''(bars 24–31, Nuit d'Été, p -> pp): thinning back into rolled chords, distant flute sigh, and dusk stillness
/// - Expressive phrase-level rubato (gentle agogic lean mid-phrase, tender ritardando into cadences).
/// - Bass & cello roots track every harmonic change cleanly (never clashing across odd bars).
/// - Pass 1+ rotates chamber orchestrations organically via Factor Oracle + prime-length Eno cycles.
extension SatieScore {
    // Expressive dynamic arc across the 32-bar form (genuine pp -> mp -> mf -> pp contour)
    private static let soirDynamicArc: [Double] = [
        0.64, 0.66, 0.70, 0.68, 0.74, 0.76, 0.72, 0.66,  // A: Twilight hush (pp)
        0.78, 0.82, 0.86, 0.84, 0.88, 0.90, 0.92, 0.86,  // A': Water reflections (mp)
        0.94, 0.98, 1.02, 1.00, 1.05, 1.08, 1.04, 0.94,  // B: Jardin féerique climax (mf)
        0.86, 0.82, 0.78, 0.74, 0.72, 0.68, 0.64, 0.58,  // A'': Dusk settling home (p -> pp)
    ]

    // Dedicated string swell for Soir d'Été: keeps A-section intimate so B-section truly blooms
    static let soirStringSwell: [Double] = [
        0.16, 0.18, 0.20, 0.22, 0.24, 0.26, 0.22, 0.18,
        0.38, 0.44, 0.50, 0.54, 0.60, 0.66, 0.72, 0.68,
        0.86, 0.94, 1.00, 1.00, 1.04, 1.06, 0.98, 0.88,
        0.70, 0.60, 0.50, 0.42, 0.34, 0.28, 0.22, 0.16,
    ]

    // Poetic Debussy Solo Flute call-and-response answers (strictly sparse: only 6 bars in the 32-bar form)
    // Each entry: (beat, MIDI note, duration in beats)
    private static let soirFluteAnswers: [[(Double, Int, Double)]] = [
        [], [], [], [], [], [], [], [],                                                // A: silent (save flute for bloom)
        [], [], [], [], [], [], [], [(2.0, 75, 2.2)],                                  // A' end: tender Eb5 pickup into B
        [], [(1.5, 79, 2.6)], [], [(2.0, 74, 2.2)],                                    // B: G5 answer -> D5 echo
        [], [(2.0, 82, 2.4)], [(1.5, 80, 2.8)], [(2.0, 77, 2.6)],                      // B peak: Bb5 -> Ab5 -> F5 sigh
        [], [], [], [(2.0, 74, 2.4)],                                                  // A'': distant D5 memory
        [], [], [(1.5, 70, 2.8)], [],                                                  // Final Bb4 breath before silence
    ]

    // Velvet Clarinet chalumeau/throat counter-tones (warm woody inner voice answering in lower register)
    private static let soirClarinetLines: [[(Double, Int, Double)]] = [
        [], [], [], [], [], [(1.5, 60, 2.6)], [], [],                                  // A: single warm C4 color on Cm9
        [], [(2.0, 58, 2.2)], [(1.5, 60, 2.6)], [(2.0, 56, 2.4)],                      // A': Bb3 -> C4 -> Ab3 warmth
        [], [(2.0, 58, 2.2)], [(1.0, 62, 3.0)], [],                                    // Abmaj13#11: velvety Lydian D4 glow!
        [(1.5, 60, 2.6)], [], [(2.0, 63, 2.4)], [],                                    // B: C4 -> Eb4 underpinning flute
        [(1.5, 60, 2.4)], [], [(1.0, 62, 3.0)], [],                                    // Abmaj13#11 climax glow
        [], [], [(2.0, 60, 2.2)], [],                                                  // A'': tender C4 echo
        [], [(1.5, 58, 2.6)], [], [],                                                  // Bb3 settling home
    ]

    /// Subtle phrase-level rubato mapping: gently leans forward mid-phrase and lingers into bar 4/8 cadences.
    private static func rubatoTime(_ beat: Double, bar: Int, spb: Double) -> Double {
        let isCadenceBar = (bar % 4 == 3)
        let isPhraseEnd = (bar % 8 == 7)
        let norm = max(0.0, min(1.0, beat / 4.0))
        // Quadratic ritardando stretch on cadence bars (~+45–85ms across beats 2..4, bounded inside bar)
        let stretch: Double
        if isPhraseEnd {
            stretch = 0.085 * norm * norm
        } else if isCadenceBar {
            stretch = 0.048 * norm * norm
        } else {
            // Subtle breathing arch within non-cadence bars
            stretch = 0.022 * sin(Double.pi * norm)
        }
        return min(3.96 * spb, max(0.0, beat * spb + stretch))
    }

    /// Snaps a written pitch smoothly to the nearest chord/figure tone when Pass 1+ Factor Oracle jumps harmonies.
    private static func snapToChord(_ written: Int, chord: ChordDef) -> Int {
        let chordPcs = Set(chord.figure.map { (($0 % 12) + 12) % 12 } + chord.held.map { (($0 % 12) + 12) % 12 })
        let wPc = ((written % 12) + 12) % 12
        if chordPcs.contains(wPc) { return written }
        var best = written
        var bestDist = 99
        for base in chord.figure {
            for oct in [-12, 0, 12, 24] {
                let cand = base + oct
                let d = abs(cand - written)
                if d < bestDist { bestDist = d; best = cand }
            }
        }
        return best
    }

    static func soirDeteBar(
        barIndex: Int,
        bar: Int,
        pass: Int,
        section: Int,
        corpusIdx: Int,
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
        let dyn = soirDynamicArc[bar]
        let extraSparse = (intensity == .still)
        let isCadenceBar = (bar % 4 == 3)
        let isPhraseEnd = (bar % 8 == 7)
        let slot = corpusIdx % barsPerForm

        // 1. TENDER ROLLED FELT-PIANO CHORD ON HARMONIC ARRIVAL (replaces mechanical 8th-note grid!)
        // In Section A & A'', a warm 3-4 note rolled left/middle-hand chord blooms gently across ~70-100ms,
        // followed by sparse inner-voice poetry. In Section A' & B, undulating 6-note Debussy water ripples flow.
        let useWaterWave = (section == 1 || section == 2) && !maSilenceWindow && !extraSparse
        let heldSorted = chord.held.sorted()
        let rollSpread = (section == 0 || section == 3) ? 0.030 : 0.022

        for (i, rawMidi) in heldSorted.enumerated() {
            // In A'' final bars or sparse mode, voice just the luminous outer shell (root, 5th/7th, top color)
            if (extraSparse || bar >= 30) && i == 1 { continue }
            let at = rubatoTime(0.0, bar: bar, spb: spb) + Double(i) * rollSpread + rng.between(0.0, 0.004)
            let vel = (0.56 + 0.08 * Double(i)) * dyn * rng.between(0.92, 1.0)
            let midi = rawMidi + shift
            bells.append(ScoredBellEvent(
                kind: .figure,
                at: at,
                midi: midi,
                duration: (isPhraseEnd ? 3.8 : 2.8) * spb,
                velocity: min(0.95, vel),
                level: 0.118 * vel,
                pan: -0.34 + 0.14 * Double(i)
            ))
        }

        if useWaterWave {
            // Undulating Debussy "Reflets dans l'eau" 6-note triplet/cross-rhythm ripple (fluid, never a sewing machine!)
            // Gently leaves beat 1 open for the rolled chord above, then ripples across beats 0.8..3.6
            let waveBeats: [Double] = isCadenceBar
                ? [1.0, 1.667, 2.333, 3.0]
                : [0.667, 1.333, 2.0, 2.667, 3.333]
            let waveIndices: [Int] = (bar % 2 == 0) ? [1, 2, 4, 3, 2] : [2, 3, 4, 5, 3]
            for (k, beat) in waveBeats.enumerated() {
                if pass > 0 && rng.nextUnit() < 0.16 { continue }
                let rawMidi = chord.figure[waveIndices[k % waveIndices.count] % chord.figure.count]
                let midi = rawMidi + shift
                // Gentle arch contour: swells subtly toward the top of the wave (k==2) then softens
                let arch = (k == 2) ? 0.94 : (k == 1 || k == 3 ? 0.80 : 0.68)
                let vel = arch * dyn * rng.between(0.88, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .figure,
                    at: rubatoTime(beat, bar: bar, spb: spb) + rng.between(-0.005, 0.009),
                    midi: midi,
                    duration: 1.15 * spb,
                    velocity: min(0.92, vel),
                    level: 0.102 * vel,
                    pan: -0.28 + 0.16 * Double(k % 4)
                ))
            }
        } else if !maSilenceWindow {
            // Section A & A'': intimate Satie/Debussy twilight breathing — just 2 or 3 poetic felt-piano echoes
            let poeticBeats: [(Double, Int)] = isPhraseEnd
                ? [(2.0, 4)]
                : [(1.5, 2), (2.5, 4), (3.25, 3)]
            for (idx, (beat, figIdx)) in poeticBeats.enumerated() {
                if extraSparse && idx == 2 { continue }
                if pass > 0 && rng.nextUnit() < 0.20 { continue }
                let midi = chord.figure[figIdx % chord.figure.count] + shift
                let vel = (idx == 1 ? 0.82 : 0.66) * dyn * rng.between(0.90, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .figure,
                    at: rubatoTime(beat, bar: bar, spb: spb) + rng.between(0.0, 0.010),
                    midi: midi,
                    duration: 1.65 * spb,
                    velocity: vel,
                    level: 0.108 * vel,
                    pan: idx == 1 ? 0.18 : -0.18
                ))
            }
        }

        // 2. FRENCH CONCERT HARP (`.glint` -> real Concert Harp):
        //    - In Section B (Jardin Féerique) and key harmonic pillars (bars 0, 4, 8, 12, 14, 24, 28):
        //      a sweeping 4-note upward Impressionist harp arpeggio!
        //    - Elsewhere on even bars in A': one glowing harp crest on beat 2.0.
        let isHarpSweepBar = (section == 2 && !isPhraseEnd) || (bar % 4 == 0 && !maSilenceWindow) || (bar == 14)
        if isHarpSweepBar && !extraSparse {
            let sweepNotes: [Int] = [chord.figure[1], chord.figure[2], chord.figure[3], chord.figure[4]]
            let noteCount = (section == 2) ? 4 : 3
            let stepSec = (section == 2) ? 0.088 : 0.115
            let startBeat = (section == 2) ? 0.0 : 2.0
            for k in 0..<noteCount {
                let raw = sweepNotes[k]
                let midi = (k == 3 && raw <= 74 ? raw + 12 : raw) + shift
                // Keep harp luminous and never shrill (<= G5 / MIDI 79)
                let clampedMidi = midi > 79 ? midi - 12 : midi
                allowed.insert(((clampedMidi % 12) + 12) % 12)
                let vel = (0.58 + 0.08 * Double(k)) * dyn * rng.between(0.90, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .glint,
                    at: rubatoTime(startBeat, bar: bar, spb: spb) + Double(k) * stepSec,
                    midi: clampedMidi,
                    duration: 2.4 * spb,
                    velocity: min(0.88, vel),
                    level: (section == 2 ? 0.092 : 0.068) * vel * (0.85 + 0.15 * cyc7),
                    pan: -0.44 + 0.28 * Double(k)
                ))
            }
        } else if section == 1 && bar % 2 == 1 && !maSilenceWindow {
            // Single shimmering harp crest in water-wave section
            let midi = min(79, chord.figure[4] + shift)
            allowed.insert(((midi % 12) + 12) % 12)
            bells.append(ScoredBellEvent(
                kind: .glint,
                at: rubatoTime(2.0, bar: bar, spb: spb),
                midi: midi,
                duration: 2.2 * spb,
                velocity: 0.62 * dyn,
                level: 0.062 * dyn,
                pan: 0.34
            ))
        }

        // 3. SINGING CANTABILE PIANO MELODY (`.melody` -> Open Studio Upright):
        //    Plays cleanly on Pass 0 and surfaces tenderly on Pass 1+ with smooth chord-tone snapping.
        let melodyFull = (pass == 0) || (pass % 3 == 0) || ((bar / 4 + pass) % 2 == 0)
        let melodyScale = melodyFull ? 1.0 : 0.42
        if pass == 0 || rng.nextUnit() >= 0.14 {
            let notes = soirDeteMelody[slot]
            for (nIdx, (beat, written, beats)) in notes.enumerated() {
                var melodicNote = (pass > 0 && corpusIdx != bar) ? snapToChord(written, chord: chord) : written
                // On Pass 2+ gently lift occasional climax notes up an octave only if staying <= Bb5 (82)
                if pass >= 2 && section == 2 && melodicNote <= 70 && rng.nextUnit() < 0.15 {
                    melodicNote += 12
                }
                let midi = melodicNote + shift
                allowed.insert(((midi % 12) + 12) % 12)
                // Phrase contour: slight warmth on first/higher note, softer landing on resolution note
                let contour = (nIdx == 0 && notes.count > 1) ? 0.94 : 1.0
                let vel = min(0.96, (0.76 + 0.20 * dyn) * contour * rng.between(0.92, 1.0) * (melodyFull ? 1.0 : 0.72))
                bells.append(ScoredBellEvent(
                    kind: .melody,
                    at: rubatoTime(beat, bar: bar, spb: spb) + rng.between(0.004, 0.014),
                    midi: midi,
                    duration: max(1.0, beats) * spb * 1.15,
                    velocity: vel,
                    level: 0.172 * vel * melodyScale,
                    pan: 0.12
                ))
            }
        }

        // 4. BREATHY DEBUSSY SOLO FLUTE CALL-AND-RESPONSE (`.comp` -> CC0 Solo Flute expvib):
        //    Enters sparingly in Section B & A'' (and shifts gently on Pass 1+) to answer the piano like Afternoon of a Faun.
        let fluteActive = (pass == 0) || ((pass + section) % 2 == 0)
        if fluteActive && !maSilenceWindow {
            for (beat, written, beats) in soirFluteAnswers[slot] {
                let snapped = (pass > 0 && corpusIdx != bar) ? snapToChord(written, chord: chord) : written
                // Keep flute strictly in its sweetest velvety register (C4..Bb5 = 60..82)
                var flMidi = snapped + shift
                while flMidi > 82 { flMidi -= 12 }
                while flMidi < 64 { flMidi += 12 }
                allowed.insert(((flMidi % 12) + 12) % 12)
                let vel = (0.64 + 0.24 * dyn) * rng.between(0.92, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .comp,
                    at: rubatoTime(beat, bar: bar, spb: spb) + 0.018,
                    midi: flMidi,
                    duration: beats * spb,
                    velocity: vel,
                    level: 0.118 * vel * (0.86 + 0.14 * cyc13),
                    pan: 0.36
                ))
            }
        }

        // 5. VELVET SOLO CLARINET COUNTER-VOICE (`.bass` bell -> CC0 Solo Clarinet susLong):
        //    Warm woody chalumeau/throat tenor voice weaving underneath A', Dbmaj9, and B-section harmonies.
        let clarinetActive = (pass == 0) || ((pass + bar / 8) % 2 == 1)
        if clarinetActive && !extraSparse && !maSilenceWindow {
            for (beat, written, beats) in soirClarinetLines[slot] {
                let snapped = (pass > 0 && corpusIdx != bar) ? snapToChord(written, chord: chord) : written
                var clMidi = snapped + shift
                while clMidi > 68 { clMidi -= 12 }
                while clMidi < 50 { clMidi += 12 }
                allowed.insert(((clMidi % 12) + 12) % 12)
                let vel = (0.58 + 0.22 * dyn) * rng.between(0.92, 1.0)
                bells.append(ScoredBellEvent(
                    kind: .bass,
                    at: rubatoTime(beat, bar: bar, spb: spb) + 0.015,
                    midi: clMidi,
                    duration: beats * spb,
                    velocity: vel,
                    level: 0.106 * vel * (0.86 + 0.14 * cyc5),
                    pan: -0.34
                ))
            }
        }

        // 6. HARMONICALLY ACCURATE BASS + CELLO + VIOLIN SECTION/SOLO VIOLIN SUSTAINED LAYERS:
        //    CRITICAL FIX: Bass root follows EVERY chord change (never clashes on odd bars!).
        sustained.append(ScoredSustainEvent(
            kind: .bass,
            at: 0.0,
            midi: chord.root + shift,
            duration: barLen + 0.45,
            level: 0.088 * dyn,
            pan: 0.0
        ))

        // Whisper-soft warm harmonic pad (lighter than Soft Light so real acoustic instruments lead!)
        for rawMidi in chord.held {
            sustained.append(ScoredSustainEvent(
                kind: .pad,
                at: 0.0,
                midi: rawMidi + shift,
                duration: barLen + 1.2,
                level: 0.0105 * dyn,
                pan: 0.0
            ))
        }

        // Real Cello Section foundation on every bar (low warm anchor) + Violin Section / Solo Violin bloom in A' & B
        let swell = soirStringSwell[bar]
        // Warm low Cello Section note on every chord change (MIDI 48..60 range -> routed to .cello)
        let celloRaw = chord.root + 12
        let celloMidi = (celloRaw > 60 ? celloRaw - 12 : celloRaw) + shift
        sustained.append(ScoredSustainEvent(
            kind: .strings,
            at: 0.0,
            midi: celloMidi,
            duration: barLen + 0.65,
            level: 0.036 * (0.55 + 0.45 * swell),
            pan: -0.32
        ))

        // High singing Violin Section + Solo Violin bloom (enters gently in A', soars in B, recedes in A'')
        if section == 1 || section == 2 || (section == 3 && bar < 28) {
            let top = chord.held.last ?? (chord.root + 24)
            let highBase = top >= 68 ? top : top + 12
            let highMidi = (section == 2 && highBase <= 70 ? highBase + 12 : highBase) + shift
            sustained.append(ScoredSustainEvent(
                kind: .strings,
                at: 0.0,
                midi: highMidi,
                duration: barLen + 0.75,
                level: 0.048 * swell * (0.85 + 0.15 * cyc11),
                pan: 0.28
            ))
        }
    }
}

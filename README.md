# Satie

Named after **Erik Satie**, who invented *musique d'ameublement* ("furniture music") in 1917 — sound meant to inhabit a room without demanding attention.

**Satie v4.2** is a native **Swift 6 + Metal** generative music engine and **120 Hz Apple EDR visualizer** living quietly in your macOS menu bar (with shared-core iPhone/iPad, Dynamic Island, StandBy, Apple Watch, Apple TV, and Vision Pro targets, natively localized in 8 languages: English, Japanese, French, Simplified Chinese, Taiwanese Traditional Chinese, Spanish, German, and Korean). Zero macOS permissions, zero subscriptions, zero network requests, zero third-party packages — **Developer ID signed & Apple notarized**.

**Website:** [strangechances.com/satie](https://strangechances.com/satie/)

<p align="center">
  <img src="docs/hero-v42.png" alt="Satie v4.2 — Six single-row channels with live multi-movement suites (Creek & After Hours)" width="100%">
</p>

## Install

### Homebrew
```bash
brew install --cask graemecode/tap/satie
```

### Direct Download (macOS)
Download the Apple-notarized [Satie-4.2.0.dmg](https://github.com/graemecode/satie/releases/latest/download/Satie-4.2.0.dmg) (macOS 15 Sequoia or later, Apple Silicon), drag **Satie** to **Applications**, and launch. No macOS privacy prompts, no virtual audio drivers, no background daemons.

### iPhone & iPad (App Store)
Download **Satie** on the [App Store](https://apps.apple.com/us/app/satie-focus-soundscapes/id6837572453) (iOS 18+ & iPadOS 18+, free, zero tracking, zero subscriptions).

---

## Six Channels, Multi-Movement Suites

Every channel synthesizes 100% offline at **48 kHz stereo** on a lock-free, zero-allocation Core Audio render thread, built on **121 FFT-verified CC0 studio acoustic samples** (dual-velocity `pp`/`mf` upright piano, yarn-mallet rosewood marimba, soft vibraphone, concert harp, friction wine glasses, orchestral cello & violin sections, solo violin, solo flute, solo clarinet, Harmon-mute trumpet, upright contrabass pizzicato, and 14 round-robin acoustic drums).

Musical channels evolve without audible loops via a linear-time **IRCAM Factor Oracle + Symbolic Constraint Grammar** and **Eno prime-length (5, 7, 11, 13-bar)** cycles, gliding seamlessly between **~2.5-minute movements** across a 1-bar common-tone *Ma* (間) concert-hall breath:

| Channel | Suite / Movements | Acoustic Palette |
| :--- | :--- | :--- |
| **FOCUS** | **Soft Light → Creek → Late Light → Moss Garden → Soir d'Été → Loops** | Daylight & Hiroshi Yoshimura *GREEN*-inspired *kankyō ongaku*: dual-velocity felt upright piano, rosewood marimba water-drop ostinatos, glassy electric-bell swells, concert harp, solo flute, chalumeau clarinet, and Eno prime piano loops. *(Opens on Soir d'Été after 20:00.)* |
| **PULSE** | **Kinetic Pulse → Night Drive → Black Circuit** | Flow & coding momentum: 108 BPM hypnotic analog + real violin duet with silky `14.40 Hz` beta shimmer, gliding into 122 BPM A-minor melodic piano house (`~5 dB` sidechain pump) and 126 BPM F♯-minor swung UK 2-step. |
| **GROOVE** | **Low Sun → After Hours** | Warm analog pocket: round-robin acoustic drums, mono upright contrabass pizzicato, Suitcase electric piano, dark strings, and smoky Harmon-mute trumpet. *(Opens on After Hours after 20:00.)* |
| **RAIN** | **Rain & Glass · Still** | Quiet atmospheric beds: non-repeating Kyoto `StochasticRainField` (`r = 0.074`, zero loop seam) with singing wine glass & vibraphone, or zero-melody suspended brown-noise stillness. *(Holds your chosen atmosphere steadily.)* |
| **DIVE** | **Deep Dive** | Evidence-based meditation engine: `8.5 → 5.5 bpm` vagal breath descent (`42%` inhale / `58%` exhale), bowed cello drone (`D2 + A2`), stochastic rain, bronze singing bowls, and post-matrix binaural depth cue. |
| **NIGHT** | **Gymnopédie → Clair de Lune → Pavane → Gnossiennes → Préludes** | Nocturnal felt upright piano, bowed cello & solo violin, and generous *ma* negative space gliding through Satie, Debussy, Fauré, and Scriabin. |

Inside the popover, tap the quiet `⏭` button or any subtle stage-floor chapter dot to glide between movements; inside **Options** (`≡`), set a fade-out **Timer** (`∞ · 25m · 45m · 90m`).

---

## Eight 120 Hz Apple EDR Visualizations

Every shader renders natively in **16-bit half-float Apple EDR** (`rgba16Float` + `extendedLinearDisplayP3`) with **`64×64` Ulichney Void-and-Cluster spatiotemporal blue-noise dithering** (`+44.44 dB` high-pass DFT) for zero OLED dark-gradient banding. Visuals dissolve automatically with the active movement (`01 Circuit`, `02 Ecology`, `03 Scope`, `04 Nocturne`, `05 Horizon`, `06 Oculus`, `07 Low Sun`, `08 Velvet`), and after **20:00 local time** all visuals shift into a **low-melanopic 2200 K ember spectrum** (`−90.4%` blue emission in `06 Oculus`).

<p align="center">
  <img src="docs/vis-oculus-circadian.jpg" alt="06 Oculus Circadian Photobiology — Day vs Night (-90.4% blue)" width="100%">
</p>

| 06 Oculus | 01 The Circuit |
| :---: | :---: |
| ![06 Oculus](docs/vis-oculus.jpg) | ![01 The Circuit](docs/vis-circuit.jpg) |
| James Turrell *Aten Reign* skyspace breathing at `5.5 bpm` with Faraday bowl caustics and automatic post-20:00 ember shift. | 240-strand 3D optical-fiber connectome + 3,200 spikes, 24-band sensor mosaic, curved Bézier impulse wires, and 4096-pt Circle of Fifths chromagram. |

| 02 Ecology Wall | 03 Phosphor Scope |
| :---: | :---: |
| ![02 Ecology Wall](docs/vis-ecology.jpg) | ![03 Phosphor Scope](docs/vis-scope.jpg) |
| Kyoto courtyard rain ripples + 5,000 stippled GPU colony agents with minimap, acoustic analytics, thermal spectrogram, and signal event log. | Smooth 255-segment `RGBA16Float` ping-pong CRT Lissajous beam with velocity-modulated dwell glow. |

| 04 Nocturne Silk | 05 Horizon |
| :---: | :---: |
| ![04 Nocturne Silk](docs/vis-nocturne.jpg) | ![05 Horizon](docs/vis-horizon.jpg) |
| Candlelit amber gold and moon-silver sumi-e ink rings triggered by live piano & cello notes over dark mirrored water. | Sugimoto / Rothko nocturnal horizon line, calm lunar dome, and perspective moonlight water caustics. |

---

## Architecture & Verification

Satie is pure **Swift 6 + Metal** (`Shaders.metal`) with **zero external packages**:

```
Sources/
├── AcousticCore/                         # Shared Swift 6 audio, DSP, formal state & math (zero UI)
│   ├── Audio/
│   │   ├── HarmonicFactorOracle.swift    # O(m) IRCAM Factor Oracle + Symbolic Constraint Grammar
│   │   ├── SatieScore.swift              # Harmonic DNA, Eno prime cycles & 1-bar Ma suite bridges
│   │   ├── GreenSuiteScore.swift         # Yoshimura 'GREEN' miniatures (Creek & Moss Garden)
│   │   ├── SoirDeteScore.swift           # Impressionist chamber suite (felt piano, harp, winds)
│   │   ├── PulseSuiteScore.swift         # Night Drive (122 BPM house) & Black Circuit (126 BPM 2-step)
│   │   ├── LowSunScore.swift             # 88 BPM Dorian acoustic pocket
│   │   ├── VelvetScore.swift             # 68 BPM 12/8 F-minor After Hours + Harmon-mute trumpet
│   │   ├── DeepMeditationEngine.swift    # Vagal breath descent, stochastic rain, bowls, cello drone
│   │   ├── HRVResonanceController.swift  # Closed-loop on-device HRV breathing resonance controller
│   │   ├── FocusSoundEngine.swift        # Lock-free AVAudioSourceNode + 16-bar SPSC event queue
│   │   ├── DSPPrimitives.swift           # 32-tap Velvet-Noise ER + colorless 8×8 FDN + mastering bus
│   │   ├── StudioSampleBank.swift        # Parallel 48 kHz decoder (121 CC0 zones) + 4-pt Hermite
│   │   ├── GrooveInstruments.swift       # Round-robin acoustic kit, upright bass & Suitcase EP
│   │   ├── PhysicalInstruments.swift     # Felt piano, PolyBLEP ZDF synth, 14.4 Hz shimmer, strings
│   │   ├── ModularAlchemy.swift          # 56-mode modal resonator bank, 14-grain Beads cloud, 3D pan
│   │   ├── AcousticDSP.swift             # 4096-pt vDSP Hann FFT, 24 log bands, Krumhansl key detector
│   │   └── RingBuffer.swift              # Lock-free SPSC stereo ring buffer (audio -> Metal thread)
│   ├── BlueNoise64.swift                 # 64×64 Ulichney Void-and-Cluster spatiotemporal blue noise
│   ├── StudioLifecycleMachine.swift      # TLA+/TLC formally verified Studio MTKView state machine
│   ├── GlobalHotKeys.swift               # Zero-permission Carbon hotkeys (⌥⌘S, ⌥⌘Space, ⌥⌘], ⌥⌘M)
│   └── Media/NowPlayingBridge.swift      # Control Center & AirPods media keys (zero permissions)
├── AcousticCircuit/                      # Native macOS app & 120 Hz Apple EDR Metal renderer
│   ├── App/SatieAppIntents.swift         # Native Apple Shortcuts, Siri, Spotlight & Focus Filters
│   ├── Renderer/Shaders.metal            # 120 Hz Apple EDR Metal pipelines + blue-noise dithering
│   ├── Renderer/MetalVisualizerView.swift# Native CAMetalLayer + CAMetalDisplayLink (zero-copy EDR)
│   ├── Renderer/SchematicOverlayView.swift# Retina CoreGraphics HUD layered over Metal
│   └── UI/                               # PopoverView (6 geometric glyphs), Studio, MiniHUD, MenuBarIcon
├── SatieLab/                             # Internal listening room for auditioning movements & DSP
├── SatieiOS/ & SatieWidgets/             # iOS 18+ app, Dynamic Island Live Activities & OLED StandBy
├── SatieWatch/                           # watchOS 11+ Taptic Breath & on-device HealthKit HRV biofeedback
├── SatieTV/                              # tvOS 18+ 4K EDR living-room skyspace
└── SatieVision/                          # visionOS 2+ spatial sanctuary
```

### Engineering & Verification Highlights
- **Real-time audio safety:** Zero heap allocations, zero locks, and zero runtime dispatches on the Core Audio render thread (`LockFreeBarQueue` + Swift 6 `Synchronization.Atomic`).
- **Colorless Velvet-Noise acoustics:** 32-tap zero-DC Optimal Velvet-Noise early-reflection diffuser feeding a colorless 8×8 orthogonal FDN and 24 dB/oct elliptical vinyl-mastering bus (strict mono sub-bass `< 120 Hz`, verified `SubCorr > 0.97` across bass-heavy worlds).
- **Infinite non-repeating form:** Linear-time *O(m)* IRCAM Factor Oracle + Symbolic Constraint Grammar verified across 256-bar runs (`100%` diatonic key purity across all scored modes).
- **Formally verified rendering lifecycle:** `StudioLifecycleMachine` modeled in **TLA+** and checked exhaustively with **TLC** (`0` violations across `6` safety/liveness invariants).
- **Zero macOS permissions:** Sandboxed with only `com.apple.security.app-sandbox`. No microphone, no audio capture, no Accessibility, and no network access.

---

## Controls & Automation
- **Global Hotkeys (zero permissions):** `⌥⌘S` summon/dismiss panel · `⌥⌘Space` play/pause · `⌥⌘]` next channel · `⌥⌘M` mute Mac output.
- **Apple Shortcuts, Siri & Focus Filters:** Native `AppIntents` (`Play Satie Soundscape`, `Pause Satie`, `Toggle Satie Playback`, `Set Satie Soundscape` Focus Filter).
- **Hardware Media Keys & AirPods:** Play/pause or glide to the next movement via macOS Control Center (`MPNowPlayingInfoCenter`).
- **Studio & Fullscreen:** `1`–`6` switch channels · `N` / `→` next movement · `Space` play/pause · `⌘F` fullscreen · `⌘M` floating Mini HUD · `⌘W` close back to menu bar.

---

## Build & Verify from Source

```bash
# Run all 24 release DSP / Factor Oracle / TLA+ / suite tests
swift test -c release

# Build release .app bundle
./scripts/build-app.sh

# Build, sign, install to /Applications, and launch
./scripts/build-app.sh --install

# Full Developer ID signed + Apple-notarized release DMG
./scripts/build-app.sh --release --install
```

## License

MIT — see [LICENSE](LICENSE). Bundled acoustic samples are CC0-1.0 public domain (Versilian Studios VSCO-2 CE, VCSL, and Wikimedia Commons); see [scripts/fetch-cc0-samples.sh](scripts/fetch-cc0-samples.sh) for exact upstream sources.

<div align="center">

# 🐜 Ant Kingdom — مملكة النمل

**A living, macro-scale 3D open-world ant adventure for Android, built with Godot.**<br/>
**مغامرة عالم مفتوح ثلاثية الأبعاد بمنظور النملة — عالم حي يتنفس من حولك.**

[![Godot](https://img.shields.io/badge/Godot-4.4%20%2F%204.6-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![Android](https://img.shields.io/badge/Android-ARM64%20·%20API%2024–36-3DDC84?logo=android&logoColor=white)](https://github.com/ahmedallam222/ant-kindom/raw/cursor/android-2.0.1-apk/ant-kingdom-2.0.1-arm64.apk)
[![Version](https://img.shields.io/badge/version-2.1.0-F2A33A)](CHANGELOG.md)
[![Tests](https://img.shields.io/badge/tests-79%2B%20headless%20suites-2EA44F?logo=githubactions&logoColor=white)](.github/workflows/godot-ci.yml)
[![Blender](https://img.shields.io/badge/Blender-glTF%202.0%20PBR-F5792A?logo=blender&logoColor=white)](scripts/blender_models/)
[![Languages](https://img.shields.io/badge/UI-Arabic%20RTL%20%2B%20English-8A63D2)](content/)

<img src="docs/screenshots/02_open_world_garden.png" alt="Ant Kingdom open-world garden at ant scale" width="100%"/>

<sub>The open-world garden: forage, fight and explore a backyard that is a whole continent to a single ant.</sub>

</div>

---

## 📲 Download Android APK (latest published: v2.0.1)

> Source is at **2.1.0** (code 220): visual overhaul, see [CHANGELOG](CHANGELOG.md). A 2.1.0 APK is not published yet.

<p align="center">
  <a href="https://github.com/ahmedallam222/ant-kindom/raw/cursor/android-2.0.1-apk/ant-kingdom-2.0.1-arm64.apk"><b>⬇️ Download ant-kingdom-2.0.1-arm64.apk</b></a>
</p>

| | |
|---|---|
| **Version** | `2.0.1` (version code `211`) |
| **Size** | 30.5 MB |
| **Architecture** | ARM64-v8a |
| **Android** | 7.0+ (API 24) · targets API 36 |
| **Native libs** | 16 KB ELF page-aligned (`zipalign -P 16` verified) |
| **Signing** | Signed debug APK (APK Signature Scheme v2/v3) |
| **Package** | `org.antkingdom.living.previews5` · fully offline, no Internet permission |

> Install: open the link on your phone, then allow “Install unknown apps” for your browser when Android asks.

---

## 🖼️ Gameplay Screenshots

| | |
|:---:|:---:|
| <img src="docs/screenshots/01_nest_sanctuary.png" alt="Nest sanctuary" width="100%"/> | <img src="docs/screenshots/03_landmark_honey_jar.png" alt="Honey jar landmark" width="100%"/> |
| **Underground Nest Sanctuary** — the colony's glowing home, storerooms and queen chamber. | **Honey Jar · Wasp Raid** — defend a spilled jar of nectar from raiding wasps. |
| <img src="docs/screenshots/04_landmark_wristwatch.png" alt="Wristwatch landmark" width="100%"/> | <img src="docs/screenshots/06_landmark_toy_blocks.png" alt="Toy blocks landmark" width="100%"/> |
| **Giant Wristwatch Gear** — climb a lost watch and turn its gear in the Violet Valley. | **Toy Blocks · Scout Rescue** — find a lost scout among towering toy blocks. |
| <img src="docs/screenshots/07_ecosystem_creatures.png" alt="Ecosystem creatures" width="100%"/> | <img src="docs/screenshots/12_boss_encounter.png" alt="Boss encounter" width="100%"/> |
| **Living Ecosystem** — worker trails, ladybugs and wildlife acting on their own. | **Boss Encounter** — read the telegraph ring and dodge the strike. |
| <img src="docs/screenshots/10_book_campaign_ui.png" alt="Campaign book" width="100%"/> | <img src="docs/screenshots/11_book_world_map.png" alt="World map book" width="100%"/> |
| **Colony Campaign** — six chapters and repeating daily bounties in the Book. | **World Map** — discovered biomes, landmarks and pins in the journal. |

---

## ✨ Highlights & World Features

- 🌍 **Seamless open-world biomes**: Garden, Forest, Desert, Swamp, Violet Valley and the Underground Nest, streamed in chunks with no loading gates.
- 🐞 **Living ecosystem AI** (`src/Ecosystem.gd`): foraging worker trails, ladybugs, snails, pill bugs, caterpillars, jumping spiders, wasps, earthworms and fireflies. Each one has its own behaviour and reacts to you and to the others.
- 🏛️ **4 interactive multi-stage landmark adventures**, each with a permanent colony bonus:
  - **Honey Jar · Wasp Raid** → nectar
  - **Giant Wristwatch · Gear** → speed
  - **Bottle Cap · Wave Gauntlet** → swarm attack
  - **Toy Blocks · Scout Rescue** → swarm size / defence
- 📖 **6-chapter colony campaign** (Forage → Landmarks → Mutate → Territory → Bosses → Survive) plus **repeating daily bounties**.
- ⚡ **Unexpected dynamic world events**: Picnic Drop, Bird-Shadow Swoop (run for cover), Sunshower / Earthworm Rush, Rival Red-Ant Ambush on your cargo.
- 👑 **Boss encounters**: the camouflaged **Orchid Mantis** and the **Pond Frog**, both with readable strike telegraphs.
- 🌐 **Native Arabic (RTL) and English** bilingual UI, switchable at any time from the journal.

---

## 🎨 3D Art & Technical Architecture

| Area | Details |
|---|---|
| **3D models** | 25 sculpted Blender glTF 2.0 `.glb` models (landmarks, ants, creatures, props), built by `scripts/blender_models/build_all_models.py` → `assets/models/` |
| **Materials** | 15 seamless PBR texture maps (albedo + normal) in `assets/textures/`, generated by `scripts/gen_pbr_textures.py` |
| **Camera** | Collision-aware third-person camera (`src/CamSolve.gd`) that never clips into stems, rocks or landmarks |
| **Rendering** | Mobile-tuned GL Compatibility renderer, ETC2/ASTC textures, frame-budgeted chunk streaming |
| **Saves** | Save schema v3, two rotating slots, automatic migration from legacy schema 1/2 saves |
| **Quality** | 79 headless Godot test suites in CI (`.github/workflows/godot-ci.yml`) |

---

## 🎮 Controls

| Action | Touch | Keyboard |
|---|---|---|
| Move | Drag left side (virtual stick) | `W` `A` `S` `D` |
| Turn camera | Drag right side | `←` `→` |
| Run | Hold **Run** | `Shift` |
| Use / interact | Context button | `E` |
| Bite | **Bite** | `Space` |
| Sense trails | **Sense** | `Q` |
| Squad: attack / carry / rally / acid | Squad buttons | `1` `2` `3` `4` |
| Swim | **Swim** | `V` |
| Dive down / rise | Hold **Down** / **Up** | `R` / `T` |
| Sneak (underground) | **Sneak** | `C` |
| Call scout companion | **Scout** | `F` |
| Zoom | **Zoom** | `Z` |
| Journal / map / campaign | **Book** | `M` or `Esc` |

---

## 🗂️ Repository Structure

```text
ant-kindom/
├── Main.tscn / project.godot   # Entry scene and Godot project (GL Compatibility)
├── src/                        # Game code: World, Ecosystem, Landmarks, Campaign, WorldEvents, Bosses, CamSolve, Hud…
├── content/                    # Arabic / English strings
├── assets/
│   ├── models/                 # 25 Blender .glb models (ants, creatures, landmarks, props)
│   └── textures/               # PBR albedo + normal maps
├── scripts/
│   ├── blender_models/         # Blender Python model builders
│   ├── gen_pbr_textures.py     # PBR texture generator
│   └── build_android_apk.sh    # ARM64 APK export + verification
├── tests/                      # Headless Godot test suites (79 in CI)
├── docs/                       # Runbook, coverage, licences, screenshots
└── .github/workflows/          # Godot CI
```

---

## 🛠️ Development, Tests & Android Build

### Run locally

```bash
git clone https://github.com/ahmedallam222/ant-kindom.git
cd ant-kindom
godot --path .            # Godot 4.4.1 stable (also exports with 4.6)
```

### Run the headless test suite (79+ cases)

```bash
export XDG_DATA_HOME="$(mktemp -d)" GODOT_SILENCE_ROOT_WARNING=1
godot --headless --path . --import
for t in $(grep -oP '(?<=TESTS=")[^"]+' .github/workflows/godot-ci.yml); do
  echo "== $t"; godot --headless --path . --script "res://tests/$t.gd" || exit 1
done
```

See [docs/RUNBOOK.md](docs/RUNBOOK.md) for the visual and legacy-save checks.

### Regenerate the Blender models

```bash
blender --background --python scripts/blender_models/build_all_models.py
```

### Export the Android ARM64 APK

```bash
# Requires Godot export templates, Android SDK (build-tools 35+) and JDK 17
GODOT=/path/to/godot scripts/build_android_apk.sh build/ant-kingdom-2.1.0-arm64.apk
```

The script exports the debug-signed APK, then checks it with `apksigner`, `zipalign -P 16`, `aapt2` badging and the 16 KB ELF alignment.

---

<div align="center">

[Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Build status](BUILD_STATUS.md) · [Developer guide](AGENTS.md) · [Licenses](LICENSES.md)

<sub>Made with Godot, Blender and a lot of tiny legs. 🐜</sub>

</div>

# Attribution and third-party licences

This file lists every third-party asset shipped with Ant Kingdom, with its source, author, licence and link. It replaces the earlier statement that the project contained no external models or images, which stopped being true when the CC0 libraries below were added.

A distributed build must make the CC BY 4.0 credit reachable from inside the game, not only from this file. This file ships in the same commit as the in-game Credits screen, and that screen carries the same attribution: it is reachable from the title screen by a Credits button and shows the Vinish credit, the CC BY 4.0 link and the modifications note, plus the CC0 sources.

## Project work

- Original design reference: the owner-supplied Ant Kingdom brief, kept private.
- Project code, shaders, UI and the three procedural models listed at the end of this file were made for this project. No public licence is granted for the game itself.

## Fonts and engine

- **Vazirmatn** variable font, 2015 The Vazirmatn Project Authors, SIL Open Font License 1.1, unaltered. Source: https://github.com/google/fonts/tree/main/ofl/vazirmatn . Licence text: `assets/OFL.txt`.
- **Godot Engine**, MIT licensed, https://godotengine.org/license/ . Two versions are in use: 4.4.1 for the project, the test suite and CI (`.github/workflows/godot-ci.yml` pins `4.4.1-stable`), and 4.6.3 for the Android export templates. The repository does not pin the Android template version; that guard lives outside this tree. Notices for the engine and its third-party components: `docs/Godot-LICENSE.txt`, `docs/Godot-COPYRIGHT.txt`.

## PBR material library (CC0 1.0)

31 sets, 119 texture maps, in `assets/materials/pbr_library/`. All are CC0 1.0 Universal: no attribution is required, and none is claimed here as a condition of use. The sources are ambientCG (https://ambientcg.com) and Poly Haven (https://polyhaven.com), and the per-set source table, including the exact asset ID and download URL for each set, is `assets/materials/pbr_library/LICENSES/SOURCES.md`. Licence texts are kept beside it: `ambientCG-LICENSE.txt`, `PolyHaven-LICENSE.txt`, `CC0-1.0-legalcode.txt`.

Modifications: source 1K maps were resized with Lanczos filtering to 1024 px (512 px for prop roughness and ambient occlusion), normals were renormalised after resizing, greyscale maps were converted to single-channel JPEG, and everything was re-encoded as JPEG. No content was painted, generated or invented: where a source set ships no ambient occlusion, no roughness map, or metalness instead of ambient occlusion, the library carries exactly what the source has.

## Bark textures (CC0 1.0)

- **bark_brown_01** by Rob Tuytel, Poly Haven, https://polyhaven.com/a/bark_brown_01 . CC0, albedo, normal and roughness at 1K. Licence note: `assets/materials/bark_brown_01/LICENSE.txt`.

## Mesh pack (CC0 1.0)

31 sourced models in `assets/models/third_party/ant-kingdom-meshes/`. Each model has its own record in `licenses/<name>.txt` with source, author and the exact changes made; `manifest.json` and `MANIFEST.md` carry the same fields. All are CC0 1.0 Universal.

| model | author | source |
|---|---|---|
| cardboard_box_01 | Rahul Chaudhary | https://polyhaven.com/a/cardboard_box_01 |
| cardboard_box_open | Kenney | https://poly.pizza/m/i1lr4yJFY0 |
| cardboard_boxes | Quaternius | https://poly.pizza/m/bs6ikOeTrR |
| clover_quaternius | Quaternius | https://poly.pizza/m/u5SOgBFiut |
| dead_branch_01 | Poly Haven | https://polyhaven.com/a/dead_quiver_branch_01 |
| dead_branch_02 | Poly Haven | https://polyhaven.com/a/dead_quiver_branch_02 |
| digital_wrist_watch | Adrian C | https://polyhaven.com/a/digital_wrist_watch |
| dry_branches_medium_01 | Rico Cilliers | https://polyhaven.com/a/dry_branches_medium_01 |
| dry_leaf_01 | Greg Zaal (photo), Rico Cilliers | https://polyhaven.com/a/dry_quiver_leaf |
| fern_02 | Rob Tuytel (scanning), Rico Cilliers (modelling) | https://polyhaven.com/a/fern_02 |
| grass_bermuda_01 | Poly Haven (Rob Tuytel, Rico Cilliers) | https://polyhaven.com/a/grass_bermuda_01 |
| honey_kenney | Kenney | https://poly.pizza/m/p92t5dG8Zd |
| jar_creativetrio | CreativeTrio | https://poly.pizza/m/XGe3q5zQ5s |
| leaf_litter_01 | Poly Haven | https://polyhaven.com/a/bark_debris_01 |
| moss_01 | Poly Haven | https://polyhaven.com/a/moss_01 |
| mushnub_quaternius | Quaternius | https://poly.pizza/m/LWKmS30Xxl |
| mushroom_hatmyguy | hat_my_guy | https://poly.pizza/m/ApDabEFWcs |
| mushroom_kenney | Kenney | https://poly.pizza/m/A2rwQyfqYG |
| mushroom_laetiporus | Quaternius | https://poly.pizza/m/mxDOl0n6zt |
| mushroom_quaternius_a | Quaternius | https://poly.pizza/m/db1tjMhmiA |
| mushroom_quaternius_b | Quaternius | https://poly.pizza/m/aOW08oSrd4 |
| pebble_01 | Poly Haven | https://polyhaven.com/a/namaqualand_stones_01 |
| pebble_02 | Poly Haven | https://polyhaven.com/a/namaqualand_stones_01 |
| pebble_03 | Poly Haven | https://polyhaven.com/a/namaqualand_stones_01 |
| pebble_04 | Poly Haven | https://polyhaven.com/a/namaqualand_stones_01 |
| pebble_05 | Poly Haven | https://polyhaven.com/a/namaqualand_stones_01 |
| pocket_watch | Poly Haven | https://polyhaven.com/a/vintage_pocket_watch |
| rock_07_medium | Poly Haven | https://polyhaven.com/a/rock_07 |
| rock_09_small | Poly Haven | https://polyhaven.com/a/rock_09 |
| stone_01 | Dario Barresi (photo), Rico Cilliers | https://polyhaven.com/a/stone_01 |
| wood_sorrel_01 | Poly Haven | https://polyhaven.com/a/shrub_sorrel_01 |

Modifications applied to the sourced meshes, as recorded per model: format conversion to binary glTF, quadric-edge-collapse decimation where a source exceeded the triangle budget, UV re-projection by nearest-point barycentric transfer with vertices split on UV seams, and rescaling from arbitrary source units to a plausible real-world size. Per-model scale factors are in the manifest.

## Player ant rig (CC BY 4.0)

- **Ant** by vinish.dev, https://vinish.dev/free-3d-models/insects . Licence: Creative Commons Attribution 4.0 International, https://creativecommons.org/licenses/by/4.0/ . Record: `assets/models/ants/ANT_VINISH_LICENSE.txt`.

Required attribution, as the author states it:

> 'Ant' by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0

Modifications to the original: no geometry was edited. The model is loaded at runtime through GLTFDocument into a node named StudioMesh under the critter body; it is scaled by ANT_VINISH_SCALE, rotated 180 degrees around Y, and offset downward so its lowest mesh vertex sits at y = 0. Its own AnimationPlayer drives the Walk and Idle animations, and the leg material is matched to the studio body material at runtime.

## Procedural models (made for this project)

- `bottle_cap`
- `cattail_clump`
- `mushroom_detailed`

These were generated for this project and carry no third-party licence. They ship no textures; they take tiling maps from the PBR library above.

## Not in this build

No Sketchfab models, no Fab or Megascans assets, and no other third-party images, music or sound files are present in this repository. If any are added later, they get their own entry here, written from their own source files, before they ship.

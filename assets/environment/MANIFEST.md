# Environment handover manifest

The archive intentionally omits every texture, mesh source, and HDRI. Download the listed Poly Haven assets, then place each file at the exact repository-relative path shown. Use the 2K JPG texture sets and 1K model/HDRI versions where named below. The preview scenes and resources expect these exact names.

## Textures

| Asset | Required file path in the repository | Poly Haven source page |
|---|---|---|
| Forest Ground 04 | `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_AmbientOcclusion.jpg` | https://polyhaven.com/a/forest_ground_04 |
| Forest Ground 04 | `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_Color.jpg` | https://polyhaven.com/a/forest_ground_04 |
| Forest Ground 04 | `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_NormalGL.jpg` | https://polyhaven.com/a/forest_ground_04 |
| Forest Ground 04 | `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_Roughness.jpg` | https://polyhaven.com/a/forest_ground_04 |
| Forest Leaves 02 | `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_AmbientOcclusion.jpg` | https://polyhaven.com/a/forest_leaves_02 |
| Forest Leaves 02 | `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_Color.jpg` | https://polyhaven.com/a/forest_leaves_02 |
| Forest Leaves 02 | `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_NormalGL.jpg` | https://polyhaven.com/a/forest_leaves_02 |
| Forest Leaves 02 | `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_Roughness.jpg` | https://polyhaven.com/a/forest_leaves_02 |
| Bark Brown 02 | `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_AmbientOcclusion.jpg` | https://polyhaven.com/a/bark_brown_02 |
| Bark Brown 02 | `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_Color.jpg` | https://polyhaven.com/a/bark_brown_02 |
| Bark Brown 02 | `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_NormalGL.jpg` | https://polyhaven.com/a/bark_brown_02 |
| Bark Brown 02 | `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_Roughness.jpg` | https://polyhaven.com/a/bark_brown_02 |
| Mossy Rock | `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_AmbientOcclusion.jpg` | https://polyhaven.com/a/mossy_rock |
| Mossy Rock | `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_Color.jpg` | https://polyhaven.com/a/mossy_rock |
| Mossy Rock | `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_NormalGL.jpg` | https://polyhaven.com/a/mossy_rock |
| Mossy Rock | `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_Roughness.jpg` | https://polyhaven.com/a/mossy_rock |

## Mesh sources

| Asset | Required file path in the repository | Poly Haven source page |
|---|---|---|
| Boulder 01 | `assets/environment/models/boulder_01/boulder_01_1k.gltf` | https://polyhaven.com/a/boulder_01 |
| Boulder 01 | `assets/environment/models/boulder_01/boulder_01.bin` | https://polyhaven.com/a/boulder_01 |
| Boulder 01 | `assets/environment/models/boulder_01/textures/boulder_01_arm_1k.jpg` | https://polyhaven.com/a/boulder_01 |
| Boulder 01 | `assets/environment/models/boulder_01/textures/boulder_01_diff_1k.jpg` | https://polyhaven.com/a/boulder_01 |
| Boulder 01 | `assets/environment/models/boulder_01/textures/boulder_01_nor_gl_1k.jpg` | https://polyhaven.com/a/boulder_01 |
| Dry Branches Medium 01 | `assets/environment/models/dry_branches_medium_01/dry_branches_medium_01_1k.gltf` | https://polyhaven.com/a/dry_branches_medium_01 |
| Dry Branches Medium 01 | `assets/environment/models/dry_branches_medium_01/dry_branches_medium_01.bin` | https://polyhaven.com/a/dry_branches_medium_01 |
| Dry Branches Medium 01 | `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_arm_1k.jpg` | https://polyhaven.com/a/dry_branches_medium_01 |
| Dry Branches Medium 01 | `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_diff_1k.jpg` | https://polyhaven.com/a/dry_branches_medium_01 |
| Dry Branches Medium 01 | `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_nor_gl_1k.jpg` | https://polyhaven.com/a/dry_branches_medium_01 |

## HDRIs

| Asset | Required file path in the repository | Poly Haven source page |
|---|---|---|
| J&E Gray 02 | `assets/environment/hdris/je_gray_02_1k.hdr` | https://polyhaven.com/a/je_gray_02 |
| Autumn Forest 04 | `assets/environment/hdris/autumn_forest_04_1k.hdr` | https://polyhaven.com/a/autumn_forest_04 |
| Mossy Forest | `assets/environment/hdris/mossy_forest_1k.hdr` | https://polyhaven.com/a/mossy_forest |
| Citrus Orchard Road | `assets/environment/hdris/citrus_orchard_road_1k.hdr` | https://polyhaven.com/a/citrus_orchard_road |

All listed assets are identified in `assets/environment/ATTRIBUTION.md` as Poly Haven CC0 1.0 resources. Regenerate Godot import data on the target machine after downloading; do not copy `.godot` cache files or import sidecars that point to another checkout's generated cache.
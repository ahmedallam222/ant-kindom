# Environment port note

This inventory lists the environment files added to the game project and the single project setting changed. The preview scenes remain unverified in the real project: Godot's full editor import did not complete here. The two scenes were rendered only in the minimal validation project. The source textures, models, and HDRIs are listed with CC0 source records in `assets/environment/ATTRIBUTION.md`.

- `assets/environment/ATTRIBUTION.md`: Poly Haven source and CC0 attribution for the added environment assets.
- `assets/environment/PORT_NOTES.md`: this file inventory and verification status.
- `project.godot` (`textures/default_filters/anisotropic_filtering_level=4`): sets the project texture sampling default to 4x anisotropy.
- `assets/environment/je_gray_02_environment.tres`: Environment resource using the J&E Gray 02 panorama, sky ambient and ACES tonemapping.
- `assets/environment/autumn_forest_04_environment.tres`: Environment resource using the Autumn Forest 04 panorama, sky ambient and ACES tonemapping.
- `assets/environment/square_metre_preview.tscn`: 1 m ground test scene with the PBR ground/leaf patch, grounded branch B, boulder, preview camera, light and J&E Gray sky.
- `assets/environment/square_metre_preview_autumn.tscn`: the same 1 m test scene with the Autumn Forest sky.
- `assets/environment/hdris/je_gray_02_1k.hdr` and `.import`: J&E Gray 02 panorama source and Godot import sidecar.
- `assets/environment/hdris/autumn_forest_04_1k.hdr` and `.import`: Autumn Forest 04 panorama source and Godot import sidecar.
- `assets/environment/hdris/mossy_forest_1k.hdr` and `.import`: alternate Mossy Forest panorama source and Godot import sidecar.
- `assets/environment/hdris/citrus_orchard_road_1k.hdr` and `.import`: alternate Citrus Orchard Road panorama source and Godot import sidecar.
- `assets/environment/materials/forest_ground_04.tres`: tiling ground PBR material with NormalGL enabled and anisotropic filtering.
- `assets/environment/materials/forest_leaves_02.tres`: leaf-litter PBR material for the preview patch, with NormalGL enabled and anisotropic filtering.
- `assets/environment/materials/bark_brown_02.tres`: triplanar bark PBR material with NormalGL enabled and the preview bark brightness adjustment.
- `assets/environment/materials/mossy_rock.tres`: triplanar rock PBR material with NormalGL enabled and anisotropic filtering.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_Color.jpg` and `.import`: Forest Ground 04 base color map and its Godot import sidecar.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_NormalGL.jpg` and `.import`: Forest Ground 04 OpenGL normal map and its Godot import sidecar.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_Roughness.jpg` and `.import`: Forest Ground 04 roughness map and its Godot import sidecar.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_AmbientOcclusion.jpg` and `.import`: Forest Ground 04 AO map and its Godot import sidecar.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_Color.jpg` and `.import`: Forest Leaves 02 base color map and its Godot import sidecar.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_NormalGL.jpg` and `.import`: Forest Leaves 02 OpenGL normal map and its Godot import sidecar.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_Roughness.jpg` and `.import`: Forest Leaves 02 roughness map and its Godot import sidecar.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_AmbientOcclusion.jpg` and `.import`: Forest Leaves 02 AO map and its Godot import sidecar.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_Color.jpg` and `.import`: Bark Brown 02 base color map and its Godot import sidecar.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_NormalGL.jpg` and `.import`: Bark Brown 02 OpenGL normal map and its Godot import sidecar.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_Roughness.jpg` and `.import`: Bark Brown 02 roughness map and its Godot import sidecar.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_AmbientOcclusion.jpg` and `.import`: Bark Brown 02 AO map and its Godot import sidecar.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_Color.jpg` and `.import`: Mossy Rock base color map and its Godot import sidecar.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_NormalGL.jpg` and `.import`: Mossy Rock OpenGL normal map and its Godot import sidecar.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_Roughness.jpg` and `.import`: Mossy Rock roughness map and its Godot import sidecar.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_AmbientOcclusion.jpg` and `.import`: Mossy Rock AO map and its Godot import sidecar.
- `assets/environment/models/boulder_01/boulder_01_1k.gltf`, `.bin`, and `.gltf.import`: Boulder 01 mesh scene, geometry buffer and Godot import sidecar.
- `assets/environment/models/boulder_01/textures/boulder_01_diff_1k.jpg` and `.import`: Boulder 01 diffuse map and its Godot import sidecar.
- `assets/environment/models/boulder_01/textures/boulder_01_nor_gl_1k.jpg` and `.import`: Boulder 01 OpenGL normal map and its Godot import sidecar.
- `assets/environment/models/boulder_01/textures/boulder_01_arm_1k.jpg` and `.import`: Boulder 01 packed AO/roughness/metallic map and its Godot import sidecar.
- `assets/environment/models/dry_branches_medium_01/dry_branches_medium_01_1k.gltf`, `.bin`, and `.gltf.import`: Dry Branches Medium 01 mesh variants, geometry buffer and Godot import sidecar.
- `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_diff_1k.jpg` and `.import`: branch diffuse map and its Godot import sidecar.
- `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_nor_gl_1k.jpg` and `.import`: branch OpenGL normal map and its Godot import sidecar.
- `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_arm_1k.jpg` and `.import`: branch packed AO/roughness/metallic map and its Godot import sidecar.

The matching imported cache outputs were copied into `.godot/imported` from the minimal validation project because the real project's full import did not finish. They are local generated cache data, not source assets. No GDScript, commits, or pushes were made for this port.

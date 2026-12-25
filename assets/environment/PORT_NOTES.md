# Environment port note

This inventory lists the environment files added to the game project and the single project setting changed. Godot 4.4.1 imported the real project, and both preview scenes were rendered from that import. The source textures, models, and HDRIs are listed with CC0 source records in `assets/environment/ATTRIBUTION.md`. Generated `.import` sidecars and `.godot/imported` cache files are local outputs and are not part of the committed kit.

- `assets/environment/ATTRIBUTION.md`: Poly Haven source and CC0 attribution for the added environment assets.
- `assets/environment/PORT_NOTES.md`: this file inventory and verification status.
- `project.godot` (`textures/default_filters/anisotropic_filtering_level=2`): sets the project texture sampling default to 4× anisotropy. Godot's enum uses `2` for 4×.
- `assets/environment/je_gray_02_environment.tres`: Environment resource using the J&E Gray 02 panorama, sky ambient and ACES tonemapping.
- `assets/environment/autumn_forest_04_environment.tres`: Environment resource using the Autumn Forest 04 panorama, sky ambient and ACES tonemapping.
- `assets/environment/square_metre_preview.tscn`: 1 m ground test scene with the PBR ground/leaf patch, grounded branch B, boulder, preview camera, light and J&E Gray sky.
- `assets/environment/square_metre_preview_autumn.tscn`: the same 1 m test scene with the Autumn Forest sky.
- `assets/environment/hdris/je_gray_02_1k.hdr`: J&E Gray 02 panorama source.
- `assets/environment/hdris/autumn_forest_04_1k.hdr`: Autumn Forest 04 panorama source.
- `assets/environment/hdris/mossy_forest_1k.hdr`: alternate Mossy Forest panorama source.
- `assets/environment/hdris/citrus_orchard_road_1k.hdr`: alternate Citrus Orchard Road panorama source.
- `assets/environment/materials/forest_ground_04.tres`: tiling ground PBR material with NormalGL enabled and anisotropic filtering.
- `assets/environment/materials/forest_leaves_02.tres`: leaf-litter PBR material for the preview patch, with NormalGL enabled and anisotropic filtering.
- `assets/environment/materials/bark_brown_02.tres`: triplanar bark PBR material with NormalGL enabled and the preview bark brightness adjustment.
- `assets/environment/materials/mossy_rock.tres`: triplanar rock PBR material with NormalGL enabled and anisotropic filtering.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_Color.jpg`: Forest Ground 04 base color map.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_NormalGL.jpg`: Forest Ground 04 OpenGL normal map.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_Roughness.jpg`: Forest Ground 04 roughness map.
- `assets/environment/materials/forest_ground_04/forest_ground_04_2K-JPG_AmbientOcclusion.jpg`: Forest Ground 04 AO map.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_Color.jpg`: Forest Leaves 02 base color map.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_NormalGL.jpg`: Forest Leaves 02 OpenGL normal map.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_Roughness.jpg`: Forest Leaves 02 roughness map.
- `assets/environment/materials/forest_leaves_02/forest_leaves_02_2K-JPG_AmbientOcclusion.jpg`: Forest Leaves 02 AO map.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_Color.jpg`: Bark Brown 02 base color map.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_NormalGL.jpg`: Bark Brown 02 OpenGL normal map.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_Roughness.jpg`: Bark Brown 02 roughness map.
- `assets/environment/materials/bark_brown_02/bark_brown_02_2K-JPG_AmbientOcclusion.jpg`: Bark Brown 02 AO map.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_Color.jpg`: Mossy Rock base color map.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_NormalGL.jpg`: Mossy Rock OpenGL normal map.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_Roughness.jpg`: Mossy Rock roughness map.
- `assets/environment/materials/mossy_rock/mossy_rock_2K-JPG_AmbientOcclusion.jpg`: Mossy Rock AO map.
- `assets/environment/models/boulder_01/boulder_01_1k.gltf` and `.bin`: Boulder 01 mesh scene and geometry buffer.
- `assets/environment/models/boulder_01/textures/boulder_01_diff_1k.jpg`: Boulder 01 diffuse map.
- `assets/environment/models/boulder_01/textures/boulder_01_nor_gl_1k.jpg`: Boulder 01 OpenGL normal map.
- `assets/environment/models/boulder_01/textures/boulder_01_arm_1k.jpg`: Boulder 01 packed AO/roughness/metallic map.
- `assets/environment/models/dry_branches_medium_01/dry_branches_medium_01_1k.gltf` and `.bin`: Dry Branches Medium 01 mesh variants and geometry buffer.
- `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_diff_1k.jpg`: branch diffuse map.
- `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_nor_gl_1k.jpg`: branch OpenGL normal map.
- `assets/environment/models/dry_branches_medium_01/textures/dry_branches_medium_01_arm_1k.jpg`: branch packed AO/roughness/metallic map.

Godot regenerates `.import` sidecars and `.godot/imported` cache files locally from these source assets. Those generated files are not committed.

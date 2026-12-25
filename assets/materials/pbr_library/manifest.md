# Ant Kingdom PBR material library

For **مملكة النمل / Ant Kingdom**, built for **Godot 4.4.1, GL Compatibility renderer**.
Target: Android arm64-v8a, mid-range phone (Honor 200 class).

Generated 2026-12-25. 20 material sets, 75 texture files, 24,613,902 bytes total (24.61 MB).

Every set is under the 2 MB budget. The largest single set is 1,953,078 bytes (1.95 MB).

Licence policy: **CC0 1.0 only. No attribution-required material is included.**

Machine-readable version of this file: `manifest.json`. Licence texts: `LICENSES/`.

---

## Summary

| # | Material | Biome | Source | Maps | Resolution | Set size |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `river_wet_soil` | river | Poly Haven brown_mud_03 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,900,526 B |
| 2 | `river_mud` | river | ambientCG Ground106 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,838,179 B |
| 3 | `river_water_edge` | river | ambientCG Ground083 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,944,403 B |
| 4 | `river_reeds` | river | Poly Haven riet_01 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,531,784 B |
| 5 | `desert_sand` | desert | ambientCG Ground093C | albedo, normal, roughness, ao | 1024/1024/512/512 | 568,969 B |
| 6 | `desert_cracked_earth` | desert | Poly Haven mud_cracked_dry_03 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,901,976 B |
| 7 | `desert_dry_stone` | desert | ambientCG Rock061 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,337,282 B |
| 8 | `forest_bark` | forest | ambientCG Bark014 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,657,191 B |
| 9 | `forest_leaf_litter` | forest | Poly Haven forest_leaves_02 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,924,849 B |
| 10 | `forest_moss` | forest | ambientCG Moss002 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,953,078 B |
| 11 | `cliff_rock` | cliff | ambientCG Rock030 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,903,915 B |
| 12 | `cliff_gravel` | cliff | ambientCG Gravel043 | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,938,241 B |
| 13 | `ant_chitin` | shared | ambientCG Leather037 | albedo, normal, roughness | 1024/1024/512 | 1,154,271 B |
| 14 | `mushroom_gills` | shared | Poly Haven ribbed_corduroy | albedo, normal, roughness, ao | 1024/1024/512/512 | 1,895,410 B |
| 15 | `mushroom_cap` | shared | ambientCG Clay005 | albedo, normal, roughness | 512/512/256 | 255,282 B |
| 16 | `pebble` | shared | Poly Haven large_pebbles | albedo, normal, roughness, ao | 512/512/256/256 | 399,872 B |
| 17 | `honey_amber` | shared | ambientCG Onyx007 | albedo, normal, roughness | 512/512/256 | 101,817 B |
| 18 | `glass_bottle` | shared | ambientCG SurfaceImperfections001 | albedo, normal, opacity | 512/512/256 | 200,115 B |
| 19 | `metal_watch_case` | shared | ambientCG Metal049A | albedo, normal, roughness, metalness | 512/512/256/256 | 36,646 B |
| 20 | `cardboard` | shared | ambientCG Cardboard002 | albedo, normal, roughness | 512/512/256 | 170,096 B |

## Godot import settings (GL Compatibility, Android ARM64)

Set these per texture in the Import dock, then press Reimport.

| Map | Compression | Mipmaps > Generate | Compress > High Quality | Normal Map | Detect 3D > Compress To |
| --- | --- | --- | --- | --- | --- |
| albedo | VRAM Compressed | on | on | Disable | Disabled |
| normal | VRAM Compressed | on | on | Enable | Disabled |
| roughness | VRAM Compressed | on | off | Disable | Disabled |
| ao | VRAM Compressed | on | off | Disable | Disabled |
| metalness | VRAM Compressed | on | off | Disable | Disabled |
| opacity | VRAM Compressed | on | off | Disable | Disabled |

GL Compatibility on Android has native ETC2 support, so VRAM Compressed resolves to ETC2 with no runtime decode. A 1024x1024 RGB8 map costs 512 KB of VRAM and a 1024x1024 RGBA8 map costs 1 MB; the matching 512x512 sizes are 128 KB and 256 KB.

Project settings worth turning on:

- Rendering > Textures > VRAM Compression > Import ETC2 ASTC: on (already on for Android exports)
- Rendering > Textures > Default Filters > Anisotropic Filtering Level: 4x (ground planes are seen at grazing angles and look blurry without it)
- Rendering > Textures > Default Filters > Default Filter: Linear Mipmap

If you script the `.import` files instead, these are the fields that matter:

- `compress/mode` = 2  (VRAM Compressed, resolves to ETC2 on Android)
- `compress/normal_map` = 1 = Enable (normal map only); 2 = Disable (everything else)
- `mipmaps/generate` = true
- `mipmaps/limit` = -1
- `detect_3d/compress_to` = 0  (stops Godot silently re-switching compression when the texture lands in 3D)
- `process/normal_map_invert_y` = false  (all normal maps here are OpenGL / +Y up, which is what Godot expects)

Notes that apply to the whole library:

- Albedo files are sRGB. Normal, roughness, AO, metalness and opacity files are linear data.
- All normal maps are OpenGL (+Y up), which is Godot's convention. Do not flip Y on import.
- Roughness, AO, metalness and opacity are single-channel greyscale JPEGs. Godot reads red for AO, green for roughness and blue for metalness, so a greyscale image works in all three slots.
- If you would rather have one texture bind than three, pack AO into R, roughness into G and metalness into B and assign that image to `ORMMaterial3D.orm_texture`. Do not assign one packed RGB image to the separate `ao_texture`, `roughness_texture`, and `metallic_texture` slots: each of those slots reads its own channel, so a shared bind would reuse the wrong channel. The separate maps are shipped because that is what the brief asked for.
- Set uv1_scale so one texture tile covers the real-world size listed per material. On a 1 m grid, uv1_scale = grid_size / tile_world_size_m.

---

## Materials

### 1. `river_wet_soil`

- **Biome:** river
- **Need:** wet soil (riverbank, dark saturated soil)
- **Source:** Poly Haven, asset `brown_mud_03` (Brown Mud 03)
- **Source page:** https://polyhaven.com/a/brown_mud_03
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** Rob Tuytel
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.286, normal 0.899. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** 1.3 m on a side
- **Set size:** 1,900,526 bytes (1.90 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `river_wet_soil_albedo.jpg` | albedo | 1024x1024 | 356,945 | sRGB | 92 |
| `river_wet_soil_normal.jpg` | normal | 1024x1024 | 1,357,372 | linear | 95 |
| `river_wet_soil_roughness.jpg` | roughness | 512x512 | 91,429 | linear | 90 |
| `river_wet_soil_ao.jpg` | ao | 512x512 | 94,780 | linear | 90 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 2. `river_mud`

- **Biome:** river
- **Need:** mud / silt with leaf debris (riverbed)
- **Source:** ambientCG, asset `Ground106` (Ground 106)
- **Source page:** https://ambientcg.com/view?id=Ground106
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.267, normal 1.325. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,838,179 bytes (1.84 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `river_mud_albedo.jpg` | albedo | 1024x1024 | 415,689 | sRGB | 92 |
| `river_mud_normal.jpg` | normal | 1024x1024 | 1,241,448 | linear | 95 |
| `river_mud_roughness.jpg` | roughness | 512x512 | 84,413 | linear | 90 |
| `river_mud_ao.jpg` | ao | 512x512 | 96,629 | linear | 90 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 3. `river_water_edge`

- **Biome:** river
- **Need:** water edge (wet sediment, algae-tinted shoreline)
- **Source:** ambientCG, asset `Ground083` (Ground 083)
- **Source page:** https://ambientcg.com/view?id=Ground083
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.169, normal 1.04. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,944,403 bytes (1.94 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `river_water_edge_albedo.jpg` | albedo | 1024x1024 | 451,944 | sRGB | 94 |
| `river_water_edge_normal.jpg` | normal | 1024x1024 | 1,279,985 | linear | 96 |
| `river_water_edge_roughness.jpg` | roughness | 512x512 | 113,534 | linear | 92 |
| `river_water_edge_ao.jpg` | ao | 512x512 | 98,940 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 4. `river_reeds`

- **Biome:** river
- **Need:** reeds (dried reed stems, reed bed)
- **Source:** Poly Haven, asset `riet_01` (Riet 01)
- **Source page:** https://polyhaven.com/a/riet_01
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** Rob Tuytel
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.209, normal 1.011. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** 2.5 m on a side
- **Set size:** 1,531,784 bytes (1.53 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `river_reeds_albedo.jpg` | albedo | 1024x1024 | 602,089 | sRGB | 94 |
| `river_reeds_normal.jpg` | normal | 1024x1024 | 764,204 | linear | 96 |
| `river_reeds_roughness.jpg` | roughness | 512x512 | 130,458 | linear | 92 |
| `river_reeds_ao.jpg` | ao | 512x512 | 35,033 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 5. `desert_sand`

- **Biome:** desert
- **Need:** sand (wind-rippled dune sand)
- **Source:** ambientCG, asset `Ground093C` (Ground 093 C)
- **Source page:** https://ambientcg.com/view?id=Ground093C
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.325, normal 1.385. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 568,969 bytes (0.57 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `desert_sand_albedo.jpg` | albedo | 1024x1024 | 133,211 | sRGB | 94 |
| `desert_sand_normal.jpg` | normal | 1024x1024 | 374,457 | linear | 96 |
| `desert_sand_roughness.jpg` | roughness | 512x512 | 49,631 | linear | 92 |
| `desert_sand_ao.jpg` | ao | 512x512 | 11,670 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 6. `desert_cracked_earth`

- **Biome:** desert
- **Need:** cracked earth (dried mud polygons)
- **Source:** Poly Haven, asset `mud_cracked_dry_03` (Mud Cracked Dry 03)
- **Source page:** https://polyhaven.com/a/mud_cracked_dry_03
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** Dario Barresi, Dimitrios Savva
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 0.985, normal 1.042. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** 1.5 m on a side
- **Set size:** 1,901,976 bytes (1.90 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `desert_cracked_earth_albedo.jpg` | albedo | 1024x1024 | 396,649 | sRGB | 90 |
| `desert_cracked_earth_normal.jpg` | normal | 1024x1024 | 1,363,539 | linear | 94 |
| `desert_cracked_earth_roughness.jpg` | roughness | 512x512 | 25,505 | linear | 88 |
| `desert_cracked_earth_ao.jpg` | ao | 512x512 | 116,283 | linear | 88 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 7. `desert_dry_stone`

- **Biome:** desert
- **Need:** dry stone (layered sandstone, sun-bleached)
- **Source:** ambientCG, asset `Rock061` (Rock 061)
- **Source page:** https://ambientcg.com/view?id=Rock061
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.343, normal 0.944. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,337,282 bytes (1.34 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `desert_dry_stone_albedo.jpg` | albedo | 1024x1024 | 278,453 | sRGB | 94 |
| `desert_dry_stone_normal.jpg` | normal | 1024x1024 | 889,322 | linear | 96 |
| `desert_dry_stone_roughness.jpg` | roughness | 512x512 | 113,517 | linear | 92 |
| `desert_dry_stone_ao.jpg` | ao | 512x512 | 55,990 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 8. `forest_bark`

- **Biome:** forest
- **Need:** bark (tree trunk, fibrous vertical grain)
- **Source:** ambientCG, asset `Bark014` (Bark 014)
- **Source page:** https://ambientcg.com/view?id=Bark014
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.159, normal 1.29. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,657,191 bytes (1.66 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `forest_bark_albedo.jpg` | albedo | 1024x1024 | 531,267 | sRGB | 94 |
| `forest_bark_normal.jpg` | normal | 1024x1024 | 903,684 | linear | 96 |
| `forest_bark_roughness.jpg` | roughness | 512x512 | 118,173 | linear | 92 |
| `forest_bark_ao.jpg` | ao | 512x512 | 104,067 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 9. `forest_leaf_litter`

- **Biome:** forest
- **Need:** leaf litter (fallen leaves and twigs)
- **Source:** Poly Haven, asset `forest_leaves_02` (Forest Leaves 02)
- **Source page:** https://polyhaven.com/a/forest_leaves_02
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** Rob Tuytel
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.064, normal 1.039. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** 3.001 m on a side
- **Set size:** 1,924,849 bytes (1.92 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `forest_leaf_litter_albedo.jpg` | albedo | 1024x1024 | 456,266 | sRGB | 86 |
| `forest_leaf_litter_normal.jpg` | normal | 1024x1024 | 1,308,870 | linear | 89 |
| `forest_leaf_litter_roughness.jpg` | roughness | 512x512 | 45,089 | linear | 82 |
| `forest_leaf_litter_ao.jpg` | ao | 512x512 | 114,624 | linear | 82 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 10. `forest_moss`

- **Biome:** forest
- **Need:** moss (dense green ground moss)
- **Source:** ambientCG, asset `Moss002` (Moss 002)
- **Source page:** https://ambientcg.com/view?id=Moss002
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.103, normal 1.107. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,953,078 bytes (1.95 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `forest_moss_albedo.jpg` | albedo | 1024x1024 | 400,775 | sRGB | 86 |
| `forest_moss_normal.jpg` | normal | 1024x1024 | 1,405,211 | linear | 89 |
| `forest_moss_roughness.jpg` | roughness | 512x512 | 55,393 | linear | 82 |
| `forest_moss_ao.jpg` | ao | 512x512 | 91,699 | linear | 82 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 11. `cliff_rock`

- **Biome:** cliff
- **Need:** rock (grey cliff face with fractures)
- **Source:** ambientCG, asset `Rock030` (Rock 030)
- **Source page:** https://ambientcg.com/view?id=Rock030
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.324, normal 1.088. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,903,915 bytes (1.90 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `cliff_rock_albedo.jpg` | albedo | 1024x1024 | 352,624 | sRGB | 86 |
| `cliff_rock_normal.jpg` | normal | 1024x1024 | 1,444,085 | linear | 92 |
| `cliff_rock_roughness.jpg` | roughness | 512x512 | 61,997 | linear | 84 |
| `cliff_rock_ao.jpg` | ao | 512x512 | 45,209 | linear | 84 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 12. `cliff_gravel`

- **Biome:** cliff
- **Need:** gravel (fine grey scree aggregate)
- **Source:** ambientCG, asset `Gravel043` (Gravel 043)
- **Source page:** https://ambientcg.com/view?id=Gravel043
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.22, normal 1.217. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,938,241 bytes (1.94 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `cliff_gravel_albedo.jpg` | albedo | 1024x1024 | 434,387 | sRGB | 90 |
| `cliff_gravel_normal.jpg` | normal | 1024x1024 | 1,308,853 | linear | 94 |
| `cliff_gravel_roughness.jpg` | roughness | 512x512 | 92,597 | linear | 88 |
| `cliff_gravel_ao.jpg` | ao | 512x512 | 102,404 | linear | 88 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot: Use the maps directly: albedo as base colour, plus normal, roughness and AO.

---

### 13. `ant_chitin`

- **Biome:** shared
- **Need:** ant chitin (fine keratin grain, semi-gloss)
- **Source:** ambientCG, asset `Leather037` (Leather 037)
- **Source page:** https://ambientcg.com/view?id=Leather037
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.051, normal 1.085. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 1,154,271 bytes (1.15 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `ant_chitin_albedo.jpg` | albedo | 1024x1024 | 80,025 | sRGB | 94 |
| `ant_chitin_normal.jpg` | normal | 1024x1024 | 959,866 | linear | 96 |
| `ant_chitin_roughness.jpg` | roughness | 512x512 | 114,380 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #5a2a18 (darken and push red-brown; the source is a light leather) **roughness:** 0.30 - 0.42 **metallic:** 0.0 **normal scale:** 1.0 **extra:** Chitin is sold by gloss, not by albedo. Keep the albedo near-uniform and let specular do the work. A rim/fresnel term helps a lot if your shader allows it.

---

### 14. `mushroom_gills`

- **Biome:** shared
- **Need:** mushroom gills (fine ribs, map radially)
- **Source:** Poly Haven, asset `ribbed_corduroy` (Ribbed Corduroy)
- **Source page:** https://polyhaven.com/a/ribbed_corduroy
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** colormass, Rico Cilliers
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.068, normal 1.143. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** 0.266 m on a side
- **Set size:** 1,895,410 bytes (1.90 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `mushroom_gills_albedo.jpg` | albedo | 1024x1024 | 425,301 | sRGB | 94 |
| `mushroom_gills_normal.jpg` | normal | 1024x1024 | 1,230,508 | linear | 96 |
| `mushroom_gills_roughness.jpg` | roughness | 512x512 | 124,017 | linear | 92 |
| `mushroom_gills_ao.jpg` | ao | 512x512 | 115,584 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #d9cbb4 (pale cream) **roughness:** 0.75 - 0.9 **metallic:** 0.0 **normal scale:** 1.0 **uv:** Map the ribs radially: give the cap underside polar UVs so the vertical ribs run from the stem out to the cap edge.

---

### 15. `mushroom_cap`

- **Biome:** shared
- **Need:** mushroom cap (smooth waxy skin)
- **Source:** ambientCG, asset `Clay005` (Clay 005)
- **Source page:** https://ambientcg.com/view?id=Clay005
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.344, normal 1.151. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 255,282 bytes (0.26 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `mushroom_cap_albedo.jpg` | albedo | 512x512 | 42,953 | sRGB | 94 |
| `mushroom_cap_normal.jpg` | normal | 512x512 | 203,616 | linear | 96 |
| `mushroom_cap_roughness.jpg` | roughness | 256x256 | 8,713 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #c9b08a **roughness:** 0.55 - 0.75 **metallic:** 0.0 **normal scale:** 1.0

---

### 16. `pebble`

- **Biome:** shared
- **Need:** pebble (rounded stones, ant-scale boulder)
- **Source:** Poly Haven, asset `large_pebbles` (Large Pebbles)
- **Source page:** https://polyhaven.com/a/large_pebbles
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** Charlotte Baglioni
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.045, normal 0.932. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** 2.0 m on a side
- **Set size:** 399,872 bytes (0.40 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `pebble_albedo.jpg` | albedo | 512x512 | 79,582 | sRGB | 94 |
| `pebble_normal.jpg` | normal | 512x512 | 289,482 | linear | 96 |
| `pebble_roughness.jpg` | roughness | 256x256 | 5,014 | linear | 92 |
| `pebble_ao.jpg` | ao | 256x256 | 25,794 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #8a8a86 **roughness:** 0.6 - 0.85 **metallic:** 0.0 **normal scale:** 1.0

---

### 17. `honey_amber`

- **Biome:** shared
- **Need:** honey / amber (warm translucent resin)
- **Source:** ambientCG, asset `Onyx007` (Onyx 007)
- **Source page:** https://ambientcg.com/view?id=Onyx007
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.185, normal None. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 101,817 bytes (0.10 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `honey_amber_albedo.jpg` | albedo | 512x512 | 86,640 | sRGB | 94 |
| `honey_amber_normal.jpg` | normal | 512x512 | 7,799 | linear | 96 |
| `honey_amber_roughness.jpg` | roughness | 256x256 | 7,378 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #c8761c **roughness:** 0.05 - 0.15 **metallic:** 0.0 **extra:** Honey is a liquid. Use a transmissive shader: transmission 1.0, IOR 1.49, roughness map for slight surface variation. The albedo is only the absorption tint. Solid amber uses the same maps at transmission ~0.6.

---

### 18. `glass_bottle`

- **Biome:** shared
- **Need:** glass bottle (smudge overlay for a transmissive shader)
- **Source:** ambientCG, asset `SurfaceImperfections001` (Surface Imperfections 001)
- **Source page:** https://ambientcg.com/view?id=SurfaceImperfections001
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.072, normal 1.229. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 200,115 bytes (0.20 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `glass_bottle_albedo.jpg` | albedo | 512x512 | 97,764 | sRGB | 94 |
| `glass_bottle_normal.jpg` | normal | 512x512 | 74,472 | linear | 96 |
| `glass_bottle_opacity.jpg` | opacity | 256x256 | 27,879 | linear | 94 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #ffffff with a faint green or blue cast **roughness:** 0.02 - 0.08 **metallic:** 0.0 **extra:** The albedo file is a stain and smudge colour map, not a base colour. Blend it onto the glass colour at low opacity, or use the opacity map as the mask for where smudges show. Transmissive shader: transmission 1.0, IOR 1.45 to 1.52.

---

### 19. `metal_watch_case`

- **Biome:** shared
- **Need:** metal watch case (polished silver)
- **Source:** ambientCG, asset `Metal049A` (Metal 049 A)
- **Source page:** https://ambientcg.com/view?id=Metal049A
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.185, normal None. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 36,646 bytes (0.04 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `metal_watch_case_albedo.jpg` | albedo | 512x512 | 24,123 | sRGB | 94 |
| `metal_watch_case_normal.jpg` | normal | 512x512 | 7,799 | linear | 96 |
| `metal_watch_case_roughness.jpg` | roughness | 256x256 | 3,617 | linear | 92 |
| `metal_watch_case_metalness.jpg` | metalness | 256x256 | 1,107 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #ffffff (leave as-is; metals take their colour from the metalness map) **roughness:** 0.15 - 0.35 **metallic:** 1.0 **normal scale:** 0.5 **extra:** For a brushed band, stretch UVs along the brushing direction. For a polished case, use a low roughness multiplier.

---

### 20. `cardboard`

- **Biome:** shared
- **Need:** cardboard (corrugated paperboard)
- **Source:** ambientCG, asset `Cardboard002` (Cardboard 002)
- **Source page:** https://ambientcg.com/view?id=Cardboard002
- **Licence:** CC0 1.0 Universal (Public Domain Dedication)
- **Licence text:** https://creativecommons.org/publicdomain/zero/1.0/legalcode (full text in `LICENSES/CC0-1.0-legalcode.txt`)
- **Author:** ambientCG
- **Tileable:** yes
- **Tileability basis:** Measured wrap-seam continuity on the delivered files: albedo 1.289, normal 1.342. A ratio near 1.0 means the wrap edge looks like any other texture detail, so the tile repeats with no visible seam. Ratios up to about 1.4 are seamless in practice.
- **One tile covers:** not published for this asset. ambientCG does not publish a reliable physical size for this asset in its API; set UV scale by eye.
- **Set size:** 170,096 bytes (0.17 MB)

| File | Role | Size (px) | Bytes | Colour space | JPEG quality |
| --- | --- | --- | --- | --- | --- |
| `cardboard_albedo.jpg` | albedo | 512x512 | 49,573 | sRGB | 94 |
| `cardboard_normal.jpg` | normal | 512x512 | 105,834 | linear | 96 |
| `cardboard_roughness.jpg` | roughness | 256x256 | 14,689 | linear | 92 |

SHA-256 of each delivered file is in `manifest.json` under `materials[].files[].sha256`.

Godot starting point: **albedo tint:** #c99a5b **roughness:** 0.8 - 0.95 **metallic:** 0.0 **normal scale:** 1.0

---

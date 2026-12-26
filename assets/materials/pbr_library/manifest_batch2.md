# Ant Kingdom material batch two

Seven CC0 PBR material sets for the kitchen and the abandoned hive, at the same processing spec as batch one. Staged for the upload agent to commit. This archive contains the files only; it contains no repository history and no branch.. Prepared 2026-12-26.

**Placing it:** Extract this archive at the repository root. Every file is already at its repo-relative path, so nothing needs moving. The root in this repository is assets/materials/pbr_library/materials/. If the repository keeps materials somewhere else, change the repo_root value below and prefix every path_in_repo with the difference; the path_in_archive values are the authoritative listing of what is inside this zip.

**repo_root is confirmed:** assets/materials/pbr_library/materials/ matches where batch one of this library lives in the repository, so every path below sits beside it.

**Committing it:** Commit every file listed under sets[].files[]. path_in_repo is where it goes. .gitignore line 15 is *.import, which does not match these .jpg files, so a plain git add on the paths will work. Do not use git add -A: Godot generates untracked files under assets/models/. Do not merge to main and do not open a PR; that is the upload agent's call, not this archive's.

Totals: 7 sets, 25 files, 8,799,241 bytes.

## Sets

### kitchen_floor_tile  (`KitchenFloorTile`)

- Group: kitchen
- Target directory: `assets/materials/pbr_library/materials/kitchen/kitchen_floor_tile`
- Source: ambientCG, asset `Tiles010`
- Source page: https://ambientcg.com/view?id=Tiles010
- Download used: https://ambientcg.com/get?file=Tiles010_1K-PNG.zip
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As ambientCG states it: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License. This applies to the downloadable asset files and the material preview renders shown for each asset on the site. You can include the raw files in your project, for example a video game."
- Maps: albedo, normal, roughness, ao
- Not shipped (source publishes none): metalness, opacity
- Set size: 659,045 bytes

Glazed white subway tile. Carries Color, NormalGL, Roughness and AmbientOcclusion. The AO map is subtle and low-frequency; it is real, not a placeholder.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/kitchen/kitchen_floor_tile/KitchenFloorTile_1K-JPG_Color.jpg` | 132,025 | `cf6f63b1bcd3a550c93cc0113b04be183964ddfc2e6f7d18964afd8b6956fc45` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_floor_tile/KitchenFloorTile_1K-JPG_NormalGL.jpg` | 291,904 | `82d80c342715d99444b9b27bb499e8857d68202a2cf8c358f0092e8da4b5ba40` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_floor_tile/KitchenFloorTile_1K-JPG_Roughness.jpg` | 194,810 | `a312614ba8d8375038b11eb0d155c07bbe066a23fcf343e77c710fdd8f49e5b9` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_floor_tile/KitchenFloorTile_1K-JPG_AmbientOcclusion.jpg` | 40,306 | `8f9f15484e61327fabf3f5b1bdf13476340e22f2cb07b5ebc32367212e3983ba` |

### kitchen_porcelain  (`KitchenPorcelain`)

- Group: kitchen
- Target directory: `assets/materials/pbr_library/materials/kitchen/kitchen_porcelain`
- Source: ambientCG, asset `Porcelain001`
- Source page: https://ambientcg.com/view?id=Porcelain001
- Download used: https://ambientcg.com/get?file=Porcelain001_1K-PNG.zip
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As ambientCG states it: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License. This applies to the downloadable asset files and the material preview renders shown for each asset on the site. You can include the raw files in your project, for example a video game."
- Maps: albedo, normal, roughness
- Not shipped (source publishes none): ao, metalness, opacity
- Set size: 148,992 bytes

READ BEFORE USE: this is near-white with an effectively flat normal map (the 1K normal is only 28 KB). That is correct for glazed porcelain, but the texture will not carry the look. It only reads as ceramic if it is given a low roughness and a specular or clearcoat response. Any tile or panel relief has to come from geometry. Used as a plain wall with default roughness it looks like grey card. The source publishes no AO map for this asset, so none is shipped.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/kitchen/kitchen_porcelain/KitchenPorcelain_1K-JPG_Color.jpg` | 25,442 | `71257c91d076c92f3f9ab67eefe1e02eb167f7fd91e6bef0d15599fa5e2b9ec5` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_porcelain/KitchenPorcelain_1K-JPG_NormalGL.jpg` | 29,303 | `ffd9aa150d29cb318fb1137c4ea6af45f5e32066cfe277092969ffa5a4ad7e29` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_porcelain/KitchenPorcelain_1K-JPG_Roughness.jpg` | 94,247 | `579652bb297668d451fa7aedd4a3dd69f61647a0d9f141f05c5357ab88cd1f7a` |

### kitchen_ash_veneer  (`KitchenAshVeneer`)

- Group: kitchen
- Target directory: `assets/materials/pbr_library/materials/kitchen/kitchen_ash_veneer`
- Source: Poly Haven, asset `ash_veneer`
- Source page: https://polyhaven.com/a/ash_veneer
- Download used: https://api.polyhaven.com/files/ash_veneer
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As Poly Haven states it: "Our assets are all licensed as CC0, which is effectively Public Domain even in jurisdictions that do not support the Public Domain. You can use our assets for any purpose, including commercial work. You do not need to give credit or attribution when using them."
- Maps: albedo, normal, roughness, ao
- Not shipped (source publishes none): metalness, opacity
- Set size: 1,219,150 bytes

Ash veneer for cabinet faces. Carries Color, NormalGL, Roughness and AmbientOcclusion. Fine grain, subtle relief, suits large flat panels.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/kitchen/kitchen_ash_veneer/KitchenAshVeneer_1K-JPG_Color.jpg` | 272,191 | `268018fde7aec145c1cf16a8da96236d2ae7f91f32ca57cadda5f4c821c161ad` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_ash_veneer/KitchenAshVeneer_1K-JPG_NormalGL.jpg` | 245,775 | `79e3d23c642e5afb1ecf3b91c55359e95e4642e996706acfe08cc0b9497a9a82` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_ash_veneer/KitchenAshVeneer_1K-JPG_Roughness.jpg` | 411,102 | `1eeb98ede28a196e84c8656f022c9196bedecfef3d14d1cd521d163291c54edd` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_ash_veneer/KitchenAshVeneer_1K-JPG_AmbientOcclusion.jpg` | 290,082 | `55a6b836ad2be58714ea25c3cc407483616b0ebf29172de11b8f52846544968d` |

### kitchen_plywood_edge  (`KitchenPlywoodEdge`)

- Group: kitchen
- Target directory: `assets/materials/pbr_library/materials/kitchen/kitchen_plywood_edge`
- Source: ambientCG, asset `Wood087`
- Source page: https://ambientcg.com/view?id=Wood087
- Download used: https://ambientcg.com/get?file=Wood087_1K-PNG.zip
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As ambientCG states it: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License. This applies to the downloadable asset files and the material preview renders shown for each asset on the site. You can include the raw files in your project, for example a video game."
- Maps: albedo, normal, roughness
- Not shipped (source publishes none): ao, metalness, opacity
- Set size: 1,635,700 bytes

Plywood edge grain. Carries Color, NormalGL and Roughness. The source publishes no AO map for this asset, so none is shipped. The grain runs horizontally in the texture; rotate UVs if an edge needs it vertical.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/kitchen/kitchen_plywood_edge/KitchenPlywoodEdge_1K-JPG_Color.jpg` | 362,095 | `b783f7614eb4d177c211f1323fb4a34cd099119e34efced067ad2bdb1249d09b` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_plywood_edge/KitchenPlywoodEdge_1K-JPG_NormalGL.jpg` | 1,091,988 | `e386eba3ff6b3afb3dd9550f08d002c4324806ac1ed6b67a2d7e0718040d7445` |
| `assets/materials/pbr_library/materials/kitchen/kitchen_plywood_edge/KitchenPlywoodEdge_1K-JPG_Roughness.jpg` | 181,617 | `a157d0edc8645987feae1f7ba4846a1d902fcdcb3c4c234aa275a313247ac946` |

### smudge_overlay  (`SmudgeOverlay`)

- Group: kitchen
- Target directory: `assets/materials/pbr_library/materials/kitchen/smudge_overlay`
- Source: ambientCG, asset `SurfaceImperfections001`
- Source page: https://ambientcg.com/view?id=SurfaceImperfections001
- Download used: https://ambientcg.com/get?file=SurfaceImperfections001_1K-PNG.zip
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As ambientCG states it: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License. This applies to the downloadable asset files and the material preview renders shown for each asset on the site. You can include the raw files in your project, for example a video game."
- Maps: albedo, normal, opacity
- Not shipped (source publishes none): roughness, ao, metalness
- Set size: 1,010,377 bytes

READ BEFORE USE: this is an OVERLAY of fingerprints, smears and stains. It is NOT glass and NOT a base colour. The Color file is a dark stain map, not an albedo. Blend it onto a surface at low opacity, or drive the Opacity map as a mask for where smudges show. Used as a flat albedo it looks wrong. The source publishes only Color, NormalGL and Opacity for this asset: there is no roughness and no AO to ship. This is the same source asset as GlassBottle in batch one, doing a different job; the names distinguish them.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/kitchen/smudge_overlay/SmudgeOverlay_1K-JPG_Color.jpg` | 336,918 | `2038bd5fa4ff3d449ac9d5d0b0aed00d1edc3d2da54ed2758c2d009245b15a6e` |
| `assets/materials/pbr_library/materials/kitchen/smudge_overlay/SmudgeOverlay_1K-JPG_NormalGL.jpg` | 400,353 | `f8910aabedb6db5e3b4f14883983dbf009fc03d6ae755652fd8288b7767b585e` |
| `assets/materials/pbr_library/materials/kitchen/smudge_overlay/SmudgeOverlay_1K-JPG_Opacity.jpg` | 273,106 | `c6322272a78a88332f8c988db7841251d5b709e44d9ba485f92c3736a720ecb3` |

### hive_chipboard  (`HiveChipboard`)

- Group: hive
- Target directory: `assets/materials/pbr_library/materials/hive/hive_chipboard`
- Source: ambientCG, asset `Chipboard004`
- Source page: https://ambientcg.com/view?id=Chipboard004
- Download used: https://ambientcg.com/get?file=Chipboard004_1K-PNG.zip
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As ambientCG states it: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License. This applies to the downloadable asset files and the material preview renders shown for each asset on the site. You can include the raw files in your project, for example a video game."
- Maps: albedo, normal, roughness
- Not shipped (source publishes none): ao, metalness, opacity
- Set size: 1,874,041 bytes

Chipboard for abandoned hive walls. Carries Color, NormalGL and Roughness. The source publishes no AO map for this asset, so none is shipped.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/hive/hive_chipboard/HiveChipboard_1K-JPG_Color.jpg` | 438,984 | `98a2426e0e6d80ae1ab70c380e5ce486f24cdcaab2aa1967c1e7d5f2e16c1f2f` |
| `assets/materials/pbr_library/materials/hive/hive_chipboard/HiveChipboard_1K-JPG_NormalGL.jpg` | 1,155,281 | `440caaf10b97386a51434217e90e1852e7a5f320f45d04413664a1aeabf3ab9e` |
| `assets/materials/pbr_library/materials/hive/hive_chipboard/HiveChipboard_1K-JPG_Roughness.jpg` | 279,776 | `addb234ed1626cc5474c98c66a77ee443b575b7a5d289f99f6145de709547f53` |

### hive_painted_metal  (`HivePaintedMetal`)

- Group: hive
- Target directory: `assets/materials/pbr_library/materials/hive/hive_painted_metal`
- Source: ambientCG, asset `PaintedMetal006`
- Source page: https://ambientcg.com/view?id=PaintedMetal006
- Download used: https://ambientcg.com/get?file=PaintedMetal006_1K-PNG.zip
- Licence: CC0 1.0 Universal (Public Domain Dedication)
- Licence text: https://creativecommons.org/publicdomain/zero/1.0/legalcode
- As ambientCG states it: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License. This applies to the downloadable asset files and the material preview renders shown for each asset on the site. You can include the raw files in your project, for example a video game."
- Maps: albedo, normal, roughness, ao, metalness
- Not shipped (source publishes none): opacity
- Set size: 2,251,936 bytes

Green painted metal with rust breakthrough, for hive fittings. The only set in this batch carrying five maps: Color, NormalGL, Roughness, AmbientOcclusion and Metalness. Drive metallic from the Metalness map, not from a constant.

| File in archive | Bytes | SHA-256 |
| --- | --- | --- |
| `assets/materials/pbr_library/materials/hive/hive_painted_metal/HivePaintedMetal_1K-JPG_Color.jpg` | 387,382 | `1f7a43dbb9d46975c6107877fa9f0d438c4f7507b30c7d32e878892dca306e56` |
| `assets/materials/pbr_library/materials/hive/hive_painted_metal/HivePaintedMetal_1K-JPG_NormalGL.jpg` | 952,321 | `c77dc1613a79c9cd64bc9b90e01567447f5a47d9a98a0de4bc9c82361987a0f5` |
| `assets/materials/pbr_library/materials/hive/hive_painted_metal/HivePaintedMetal_1K-JPG_Roughness.jpg` | 315,859 | `60457e6a2df7a8defe65ff831d34524f249120d69f16b7226b3b44ee638f397d` |
| `assets/materials/pbr_library/materials/hive/hive_painted_metal/HivePaintedMetal_1K-JPG_AmbientOcclusion.jpg` | 442,148 | `c4bc6ec1af4a0bf8c9958b47ed776695804e5ccc5b725f6ace7d57094c492695` |
| `assets/materials/pbr_library/materials/hive/hive_painted_metal/HivePaintedMetal_1K-JPG_Metalness.jpg` | 154,226 | `01c9448045f5a454865ac0f84cb1c2f655574d862b04bc0123638d47b9d8328d` |

## Verification

Every file in this archive was re-opened after processing and checked for: byte size matches the manifest, SHA-256 matches the manifest, dimensions match, the JPEG decodes, and the image is not blank. All 25 passed. Tileability was measured on the delivered albedo and normal of every set by comparing the wrap edge against ordinary neighbouring-pixel difference; ratios near 1.0 mean no visible seam. All seven are between 0.95 and 1.40.

## Licence

All seven sets are CC0 1.0 Universal. No attribution is required and no attribution-required material is used.

## Naming and processing

<AssetId>_<tier>-JPG_<MapToken>.jpg, tokens Color, NormalGL, Roughness, AmbientOcclusion, Metalness, Opacity. NormalGL is OpenGL +Y up.

Uniform 1K. Albedo resized to 1024 with Lanczos, JPEG quality 94, 4:2:0. Normal resized to 1024 with Lanczos then renormalised, JPEG quality 96, 4:4:4 (chroma subsampling would destroy the direction data). Roughness, AO, metalness and opacity greyscale, JPEG quality 92. Source data was each publisher's 1K tier.


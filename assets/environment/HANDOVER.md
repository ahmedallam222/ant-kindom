# Hand over to Cursor Agent

Unzip this archive at the repository root so the `assets/environment/` paths match. Download every asset in `assets/environment/MANIFEST.md` from its listed Poly Haven page and save it to the exact path shown. Then import locally in Godot and render both preview scenes.

Under `[rendering]` in `project.godot`, add this line if it is not already present:

```ini
textures/default_filters/anisotropic_filtering_level=4
```

Keep the existing dynamic day/night environment and the approved ground and lighting unchanged. This kit contains no texture files, mesh files, HDRIs, or generated Godot import cache.
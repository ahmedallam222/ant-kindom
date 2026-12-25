# Hand over to Cursor Agent

Use the checked-in files under `assets/environment/`. The textures, mesh sources, and HDRIs listed in `assets/environment/MANIFEST.md` are already in the repository. Import locally in Godot and render both preview scenes.

Under `[rendering]` in `project.godot`, keep this line if it is not already present:

```ini
textures/default_filters/anisotropic_filtering_level=2
```

Godot stores this setting as an enum: `2` is 4× anisotropic filtering. `4` would select 16×.

Keep the existing dynamic day/night environment and the approved ground and lighting unchanged. Source assets are included. Only the generated Godot import cache needs to be regenerated locally.

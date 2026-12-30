# Known limits of the measurements

Three checks in this repository have each said "fine" about something that was not fine. Read this
before trusting any of them.

## A projected point is not a thing on screen

`Camera3D.unproject_position()` on a point that sits under or behind the camera returns a number
that looks like a screen position and is not one. Measuring the web in the nest, its origin
projected to **y = 514 in a 360 px tall frame** while the web filled half the view; the same point
projected to y = 403 at another spot where the web was still plainly visible.

The projection of an object's origin tells you nothing about whether the object is drawn, and its
absence from the frame rect does not mean the object is off screen. Render the frame and look.

## `game.ui.labels` is not the UI

The overlap sweep walks `game.ui.labels` and compares Label rectangles. Anything the HUD draws that
is not in that dictionary is invisible to it, so it reports zero overlaps while the picture shows
two bars on top of each other.

Known to live outside it: the gate badges in `Frontier.markers()`, which are `Label3D` nodes in the
3D scene, positioned in the world and drawn behind the 2D HUD.

A sweep over `game.ui.labels` answers "do the labels I know about collide", never "does the screen
collide". Any new overlap check has to say which elements it can see.

## Rectangles prove absence, never presence

Two non-overlapping Label rectangles do not prove the screen is clean: the drawn box may be larger
than the label's rect, the text may be scaled, and a 3D element may sit on top. The measurement can
rule a collision out for the elements it sees; only the frame shows what a player sees.

Measure, then look, then say it is done.

## A thumbnail is not readable evidence

Reading text off a downscaled frame is not evidence. A 640x360 frame of the way down appeared to
show a bar reading "the opening is 15.4 m away"; a dump of every visible `Label` and `Label3D` in
that scene contained no such element - the only distance readout was the quest marker `152m`. The
text was invented by the eye, not drawn by the game.

The same rule as the flag: a human review of a small image can read a string that is not there.
When the exact text matters, dump the nodes; when the layout matters, render at play size.

## The garden bounds are not the world bounds

`World` clamps inside the garden to ±35.5 x ±29.5, and it is easy to read that as "the world", so a
target at x = 148 looks unreachable. It is not: `BiomeRegistry.RIVER_RECT` is
`Rect2(77.0, -55.0, 78.0, 110.0)`, so the walkable world runs to x = 155 through the five expanded
biomes. Placing the player at (148, 0) and ticking leaves them standing there.

A coordinate outside the garden rectangle is not a broken coordinate. Check `in_expanded()` and the
`*_RECT` constants before calling a position impossible.

## Import settings have to be in the repository

`.gitignore` carried `*.import` with a single exception for `assets/models/**`. That made every
texture import setting local-only: the CI checkout had no `.import` for `assets/environment/**`,
`assets/materials/**` or `assets/textures/**`, so it imported those with the defaults and shipped
them lossless no matter what the working copy said.

The size work measured nothing for weeks because of it: 262 files were rewritten locally, and the CI
log printed `compress/mode=0`, `vram_texture: false`, `size_limit=0` from the checkout.

A build that depends on settings outside the repository does not reflect what you see locally - in
format, filtering and mipmaps as much as in size. Track the `.import` files.

## targetSdk is 34 until the gradle build is fixed - settle it before publishing

The export uses the prebuilt Android template (`gradle_build/use_gradle_build=false`), and Godot
only accepts `gradle_build/min_sdk` and `gradle_build/target_sdk` on a gradle build: with the
prebuilt template the export refuses to run while either override is set. So the APK carries the
values compiled into Godot 4.4.1's template, `minSdk 24` and `targetSdk 34`, not the pinned
`24 / 36` this project used to declare.

`34` is fine for the test builds. It is not fine for publishing: Google Play requires a current
target API level for new uploads, and that number moves every year. Before the first store upload,
look up the level Play asks for at that time on the official Play Console requirements page - not
from memory - and raise it.

Raising it means fixing the gradle build in CI, not changing a number in the project. The attempt
in run 52658470383 turned gradle on and the export aborted before gradle ran: the export reads the
Android build template's version stamp (`res://android/build/.build_version`) and reported it
missing, because the template had been written into the checkout by hand instead of installed by
the editor for the exact 4.4.1-stable build. `android/build/` is also in `.gitignore`, so nothing
about the template is in the repository.

When this comes back: install the template with
`godot --headless --install-android-build-template --path .` using the same editor build that
exports, let Godot write the version stamp itself, and only then set `min_sdk`/`target_sdk`.

# Performance: what is measured, and what is not

Read this before optimising anything, and before quoting a frame rate.

## Not measured: the device frame rate

Nobody has measured this game's frame rate on real hardware. There is no phone and no GPU in the
development sandbox: every frame rendered here goes through llvmpipe, the software rasterizer.
Measured on that renderer at 960x540, fx=1:

| Where | Per frame | Frame rate |
|---|---|---|
| inside the nest | 339.7 ms | 2.9 fps |
| outside in the garden | far slower than 115 s for 12 frames | < 0.1 fps |

Those numbers describe llvmpipe, not the game. Do not tune the game against them and do not quote
them as the game's performance. `docs/FAR-SITE-FRAME-COST.md` is one example of how misleading the
software renderer is: a frame that never completed there was 1 552 near-edge-on triangles.

## Measured: the CPU work per frame

`tests/frame_budget.gd` measures the work the game does on the CPU, which does not depend on the
GPU. It passes 14/14, and the worst preparing frame is 12.57 ms, with room swaps at 3.70 ms and a
save commit at 2.29 ms. That is the only performance number in this repository that means anything
without a device.

## What this leaves open

- The frame rate on a mid-range Android phone, which is the target platform, is unknown.
- Whether the quality presets do what they claim on that phone is unknown.
- A web export would put the same question in front of every player on hardware we have never seen.

Shipping without a device measurement means the first real player answers these questions for us.
That is a deferred risk, not a solved one.

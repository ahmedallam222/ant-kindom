# Renewable sources, and the one that is not

What the colony can harvest more than once, and what it can only ever take once. This matters for
the hunger clock: if the world ran out of food, the clock would become a dead end.

## Renewable (30 s cooldown each)

| Node | Yields | Cooldown |
| --- | --- | --- |
| `fr_glow` glow-fruit | +2 food | 30 s |
| `fr_resin` resin-fruit | +1 food | 30 s |
| `ms_firefly` firefly moss | +1 food | 30 s |
| `ms_herb` herb moss | +1 food | 30 s |
| `cl_amber` amber cluster | +2 food | 30 s |

All of these live in `src/BiomeInteract.gd`, gated on `secs >= *_at + 30.0`, and each resets its own
timestamp when harvested. A single glow-fruit therefore feeds the colony for 40 s (20 s per ration,
2 food), which is why the map cannot be stripped bare.

## One-shot

`rv_scoop` (the river waterfall scoop) fires exactly once per save: it sets `scoop = true` and keeps
no timestamp, so there is no cooldown and no second harvest. Treat it as a story beat, not a food
source. It is deliberately not part of the renewable loop, and nothing in the hunger design depends
on it.

## Why it is written down

Because a hunger clock is only fair if the food is there. Every renewable node above is reachable
from the start area, and the eight loose food items scattered around the nest give the first few
minutes for free while the player finds them.

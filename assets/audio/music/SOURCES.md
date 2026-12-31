# Music sources

Both tracks are CC0, checked on the source page on 2026-12-31. CC0 means no attribution is required;
this file exists so the answer to "where did this come from" is in the repository.

| File in the repo | Source | Page checked | Licence on that page |
| --- | --- | --- | --- |
| `nest_calm.ogg` | https://opengameart.org/content/dungeon-ambience (file `dungeon002_0.ogg`) | 2026-12-31 | CC0 |
| `deep_calm.ogg` | https://opengameart.org/content/cave-theme (file `cave%20themeb4.ogg`) | 2026-12-31 | CC0 (the page also offers OGA-BY 3.0; CC0 is used) |

FreePD.com, which was the first place to look, is closed as of 2026-12-31 ("Site Closed").

## What was done to them

Neither file loops as shipped: `dungeon002_0.ogg` opens with 1.7 s of silence and ends with 4.3 s of
it, and `cave_themeb4.ogg` opens with 0.4 s of silence and is cut off mid-phrase at 280 s. Looping
either one as-is puts a gap at the seam every few minutes.

Each was trimmed to its first and last non-silent sample, the tail was crossfaded into the head
(1.5 s for the nest bed, 2.0 s for the deep bed), normalised to -20 LUFS with a -2 dBTP ceiling, and
re-encoded to Ogg Vorbis q3.

The seam was measured after processing: sample-to-sample step at the loop point against the 99th
percentile of ordinary sample-to-sample steps inside the track.

- `nest_calm.ogg`: 198.50 s, 1.75 MB, seam step 0.037 against a p99 of 0.035, so the seam is no
  sharper than the signal's own motion. No click.
- `deep_calm.ogg`: 277.20 s, 1.74 MB. The seam step was 0.039 against a p99 of 0.008, five times the
  ordinary motion, which would click. A 5 ms equal-power micro-fade at each end took the step to
  0.000. The cost is a 10 ms dip at the loop point, which is inaudible on a pad.

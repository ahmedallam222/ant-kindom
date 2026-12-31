# What an absence costs

Leaving the game used to be free. Hunger was stepped only in the live loop and the thief only while
the player was there to stop it, so ten minutes away moved the pantry by exactly zero: stocks 12 ->
12, measured.

Now an absence has a price, and the price is a function of how long the player was gone.

## The clock is not the player's clock

`World.away_units` maps real seconds to simulation units:

| real time away | simulation time | units per second |
|---|---|---|
| first 8 hours | 72 units/s | 1 real second = 0.2 colony seconds |
| up to 72 hours | 12 units/s | 1 real second = 0.033 colony seconds |
| beyond that | 1 unit/s | 1 real second = 0.0028 colony seconds |

So **ten real minutes away is two minutes of colony time**, and eight real hours away is 96 minutes.
This is deliberate: the player comes back to a colony that moved on, not to one that froze. It also
means an absence is much cheaper than it looks. Do not "fix" the eat rate to make absences bite -
the dial is this dilation, and it is set on purpose.

## The prices

`src/AwayRates.gd` holds every number, and nothing else does:

- `HUNGER_OFFLINE = 0.5` - the colony eats at half its live rate while the player is away, so filling
  the pantry before leaving is a decision rather than a chore.
- `THIEF_VISITS_MAX = 3` - the thief visits at most three times per absence, counted absolutely. Eight
  hours away is not sixteen times thirty minutes, or a player who closed the game for a day comes
  back to a colony that was punished for it.
- Nothing dies and nothing locks: an empty pantry stops growth, and that is all it does.
- An absence before the colony's first worker is free. The game does not charge a player who is still
  learning what the loop is.

## Measured cost (10 workers, pantry 4000)

| real absence | colony time | rations lost | thief visits |
|---|---|---|---|
| 10 minutes | 2 minutes | 4 | 0 |
| 30 minutes | 6 minutes | 17 | 2 |
| 1 hour | 12 minutes | 31 | 3 |
| 8 hours | 96 minutes | 183 | 3 |

## The rule that keeps it honest

The bill is computed once from the elapsed time - `AwayRates.absence(seconds, workers, stocks)` - not
stepped slice by slice. The first version stepped it inside the simulation, and the same 160-second
absence resumed once and resumed twice left different pantries: `tests/nursery.gd` caught it as two
resumes disagreeing.

`tests/away_cost.gd` holds the line: the same absence sliced 1, 2, 10 and 100 ways must land on the
same pantry and the same snapshot, and any difference fails the build.

## What the recap says

The return line names the causes, not only the net:

```
40 min  /  pantry -60  ·  the thief came 2 x 3  ·  the colony ate 54  ·  no food for 6 min
```

"The pantry fell by 63" tells the player nothing about what to do next. "The thief came twice and
took 6, the colony ate 54, and it stood empty for 6 minutes" tells them to fill the pantry before
leaving.

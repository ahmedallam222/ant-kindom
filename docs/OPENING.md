# The first minute

A new game starts inside the nest with empty hands. Before this, the goal line was empty indoors and
the first thing the game asked for was a story quest inside a human house, so a new player had
nothing to go on.

## The chain

1. **Carry a piece of food** - a crumb sits 2.4 m from the spawn. The line says so from the first
   frame, indoors, before anything else can claim it.
2. **Store it in the pantry** - one ration, the normal amount. The line moves on.
3. **Take the stores to the queen** - an egg costs 2 stores, which is why step 2 comes first. The
   egg is visible at the queen, the HUD counts it down, and the line says a worker is on the way.
4. The story quest (the White Lands behind the fridge) is untouched and becomes the objective after
   the colony has grown once.

A notice used to replace the goal line outright, so picking food up hid the one sentence telling the
player what to do. During the opening the goal draws on top and the notice under it.

## Decision: no bonus for the first delivery

The first delivery was briefly worth 3 rations instead of 1, so the pantry number would visibly jump
on screen. It was removed: it broke six economy tests (`campaign`, `depths`, `run_all`,
`colony_life` and the fungus shipment tests), all of which count exact stores, and those tests are
right - the colony's stores are the colony's stores.

**The tests are the reference, not the demo.** A future change that wants a bigger first payoff has
to earn it in the economy and update those invariants deliberately, not add a number to make a
recording look better.

The visible payoff is the egg instead: the stores the player just banked buy the queen's first egg,
which is a change the player can watch happen and which teaches what the pantry is for.

## How long the surface larder lasts: about five minutes, on purpose

The surface holds 24 rations of loose food and nothing ever adds to it; the thief is the only thing that takes
away from the number besides the player. Both a ten-worker and a nine-worker colony collect all 24 in under
five minutes, and the pantry then sits at 24 while nothing else on the surface can be gathered.

That is the design, not an accident: the surface is the opening and the rooms are the game. 24 rations is 12
eggs, and one level 1 fungus room out-produces the whole surface in five minutes (38 food collected in five
minutes against the surface's 24), with level 3 at 426. Raising the supply, respawning the map or lowering the
room yields would only delay the moment the player has to understand that.

So the line has to carry the handover: the moment the surface is empty, `Hud.guidance_key()` names the farm if
the colony has none and the bank if it does, instead of asking for food that is no longer there. Measured
before the fix: with the pantry and the map both empty the line read `obj_white`, then sat on a story notice at
minutes 6, 8 and 12 and never named the farm or a trip.

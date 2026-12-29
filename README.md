# Polestar Straight Arrow

A small add-on to [Polestar](https://github.com/Polestar-Guides/polestar) for WoW: Forever. The arrow points straight at your objective, and the walking route still shows on the minimap and world map.

Polestar has one switch for both, "Walk real paths". On, the arrow follows the route's bends. Off, the arrow points straight and the route becomes a straight line too. This addon keeps the switch on and turns only the arrow.

## What the arrow points at

- The objective, when you can walk there.
- The next flight master, dock or lift, when the route has a ride in it.

The number under the arrow is still Polestar's: the yards left along the route, not the straight-line distance. The arrow knows nothing of cliffs or water, so look at the minimap for the way round.

## Use

Install it and log in. The first time, it turns "Walk real paths" on in Polestar if you had it off, and says so in chat. It does that once. Turn the switch off again later and it stays off.

The minimap line needs Polestar's "Route lines" and "Route on the minimap", both on by default.

`/psa off` gives the arrow back to Polestar, `/psa on` straightens it again, and `/psa` shows the state and names any Polestar setting that hides the route.

## Known limits

It wraps one function inside Polestar (tested with 0.5.1). If an update renames it, the arrow goes back to Polestar's own and `/psa` says what is missing. If you handed the arrow to TomTom or another addon, this one changes nothing.

## Install

Copy the folder to `Interface\AddOns\PolestarStraightArrow` in your `_forever_` game folder and restart the game. Needs Polestar.

## Licence

MIT. Polestar belongs to its own authors and is not part of this repository.

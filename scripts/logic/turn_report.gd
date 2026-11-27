class_name TurnReport
extends RefCounted
## What happened during one sprout turn, step by step, so the view can animate it.
## Filled by Rules.sprout_turn; pure data without any scene dependency.

## Board right after doubling and capping at 9 (before any sprout spreads).
var grown: GameState = null
## Board after spreading (before overcrowding). On a loss it is the final board.
var spread: GameState = null
## Each spreading sprout: the cell it leaves (`spread_from[i]`) and where it lands
## (`spread_to[i]`), in the order the rules processed them.
var spread_from: Array[Vector2i] = []
var spread_to: Array[Vector2i] = []
## Cells emptied by overcrowding.
var overcrowded: Array[Vector2i] = []
## True when a sprout reached the fighter's cell.
var lost: bool = false

class_name Campaign
extends RefCounted
## Campaign-wide counters (GAME_DESIGN.md, chapter 8). The sum of sprouts killed in the
## completed campaign levels travels in the level `source` dictionary, so it is saved
## together with the game.

const TYPE := "campaign"
const KILLS_KEY := "campaign_kills"


static func is_campaign(source: Dictionary) -> bool:
	return source.get("type") == TYPE


## Source of a campaign level; `completed_kills` = kills in the levels before it.
static func source_for(level: int, completed_kills: int = 0) -> Dictionary:
	return {"type": TYPE, "level": level, KILLS_KEY: completed_kills}


## Kills in the completed campaign levels (0 for old saves without the value).
static func completed_kills(source: Dictionary) -> int:
	return maxi(int(source.get(KILLS_KEY, 0)), 0)


## "Zničené celkem": completed levels plus the level being played.
static func total_kills(source: Dictionary, state: GameState) -> int:
	return completed_kills(source) + state.kills


## Source of the next level after winning the current one.
static func next_source(source: Dictionary, state: GameState) -> Dictionary:
	return source_for(int(source.get("level", 0)) + 1, total_kills(source, state))

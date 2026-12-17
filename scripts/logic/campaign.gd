class_name Campaign
extends RefCounted
## The two campaigns (GAME_DESIGN.md, chapter 8): the official one (`levels/`) and
## "Moje kampaň" (MyCampaign). Which campaign and level is played, and the sum of sprouts
## killed in its completed levels, travel in the level `source` dictionary, so they are
## saved together with the game.

const TYPE := "campaign"
const MY_TYPE := "my_campaign"
const KILLS_KEY := "campaign_kills"


## True for both campaigns (not for a level tried out from the editor).
static func is_campaign(source: Dictionary) -> bool:
	return source.get("type") in [TYPE, MY_TYPE]


static func is_my_campaign(source: Dictionary) -> bool:
	return source.get("type") == MY_TYPE


static func level_number(source: Dictionary) -> int:
	return int(source.get("level", 0)) if is_campaign(source) else 0


## Source of a campaign level; `completed_kills` = kills in the levels before it.
static func source_for(level: int, completed_kills: int = 0, type: String = TYPE) -> Dictionary:
	return {"type": type, "level": level, KILLS_KEY: completed_kills}


## Kills in the completed campaign levels (0 for old saves without the value).
static func completed_kills(source: Dictionary) -> int:
	return maxi(int(source.get(KILLS_KEY, 0)), 0)


## "Zničené celkem": completed levels plus the level being played.
static func total_kills(source: Dictionary, state: GameState) -> int:
	return completed_kills(source) + state.kills


## Source of the next level of the same campaign after winning the current one.
static func next_source(source: Dictionary, state: GameState) -> Dictionary:
	return source_for(level_number(source) + 1, total_kills(source, state), str(source.get("type")))


## Source of the first level of the same campaign, from zero.
static func first_source(source: Dictionary) -> Dictionary:
	return source_for(1, 0, str(source.get("type", TYPE)))


static func level_exists(source: Dictionary) -> bool:
	var number := level_number(source)
	if is_my_campaign(source):
		return MyCampaign.level_exists(number)
	return is_campaign(source) and LevelLoader.level_exists(number)


## The level the source points to, or null.
static func load_level(source: Dictionary) -> GameState:
	var number := level_number(source)
	if is_my_campaign(source):
		return MyCampaign.load_level(number)
	return LevelLoader.load_level(number) if is_campaign(source) else null

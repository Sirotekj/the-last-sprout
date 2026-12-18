class_name Campaign
extends RefCounted
## The two campaigns (GAME_DESIGN.md, chapter 8): the official one (`levels/`) and
## "Moje kampaň" (MyCampaign). Which campaign and level is played, the sums of sprouts
## killed and turns played in its completed levels and the id of this playthrough (for
## Top Ten) travel in the level `source` dictionary, so they are saved together with the game.

const TYPE := "campaign"
const MY_TYPE := "my_campaign"
const KILLS_KEY := "campaign_kills"
const TURNS_KEY := "campaign_turns"
const RUN_KEY := "run"


## True for both campaigns (not for a level tried out from the editor).
static func is_campaign(source: Dictionary) -> bool:
	return source.get("type") in [TYPE, MY_TYPE]


static func is_my_campaign(source: Dictionary) -> bool:
	return source.get("type") == MY_TYPE


static func level_number(source: Dictionary) -> int:
	return int(source.get("level", 0)) if is_campaign(source) else 0


## Source of a campaign level; the completed values are the sums of the levels before it.
static func source_for(level: int, completed_kills: int = 0, type: String = TYPE,
		completed_turns: int = 0, run: String = "") -> Dictionary:
	return {"type": type, "level": level, KILLS_KEY: completed_kills,
		TURNS_KEY: completed_turns, RUN_KEY: run}


## Source of the first level of a new playthrough of the campaign `type`.
static func new_run(type: String = TYPE) -> Dictionary:
	return source_for(1, 0, type, 0, new_run_id())


## Unique id of one playthrough (one Top Ten entry at most).
static func new_run_id() -> String:
	return "%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]


static func run_id(source: Dictionary) -> String:
	return str(source.get(RUN_KEY, ""))


## Kills in the completed campaign levels (0 for old saves without the value).
static func completed_kills(source: Dictionary) -> int:
	return maxi(int(source.get(KILLS_KEY, 0)), 0)


## "Zničené celkem": completed levels plus the level being played.
static func total_kills(source: Dictionary, state: GameState) -> int:
	return completed_kills(source) + state.kills


## Turns in the completed campaign levels (0 for old saves without the value).
static func completed_turns(source: Dictionary) -> int:
	return maxi(int(source.get(TURNS_KEY, 0)), 0)


## Player's actions in the level. `state.turn` is the turn being played: it counts the
## last action only when the level is over (won or lost).
static func level_turns(state: GameState, finished: bool) -> int:
	return maxi(state.turn if finished else state.turn - 1, 0)


static func total_turns(source: Dictionary, state: GameState, finished: bool) -> int:
	return completed_turns(source) + level_turns(state, finished)


## Source of the next level of the same campaign after winning the current one.
static func next_source(source: Dictionary, state: GameState) -> Dictionary:
	return source_for(level_number(source) + 1, total_kills(source, state), str(source.get("type")),
		total_turns(source, state, true), run_id(source))


## Number of levels in the campaign of the source.
static func level_count(source: Dictionary) -> int:
	if is_my_campaign(source):
		return MyCampaign.count()
	return LevelLoader.campaign_numbers().size() if is_campaign(source) else 0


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

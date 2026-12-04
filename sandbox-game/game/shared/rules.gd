extends RefCounted
## Game rules shared by client and server. The SERVER is the one that enforces them;
## the client only uses them to show friendly messages early.

const PLAYER_NAME_MIN := 3
const PLAYER_NAME_MAX := 16
const WORLD_NAME_MIN := 3
const WORLD_NAME_MAX := 24

const MAX_ACCOUNTS_PER_DEVICE := 3        # anti-bot layer 3
const MAX_NEW_WORLDS_PER_DAY := 5         # per account, stops world spam
const MAX_PLAYERS_PER_WORLD := 100
const RECENT_WORLDS_MAX := 10
const TOP_WORLDS_MAX := 8
const MAX_REQUESTS_PER_SEC := 10          # anti-bot layer 1 (per session)
const MAX_ACTIONS_PER_SEC := 6            # punch/place (the app does 5 per second)
const REACH_TILES := 4.5
const CHAT_MAX_LEN := 120
const CHAT_RATE_COUNT := 3                # max 3 messages ...
const CHAT_RATE_WINDOW := 5.0             # ... per 5 seconds
const MAX_FRIENDS := 20

## New accounts are limited until BOTH are reached (anti-bot layer 2).
const ESTABLISHED_PLAYTIME := 3 * 3600
const ESTABLISHED_LEVEL := 5
## Daily caps (anti-bot layer 2): breaks per day before rewards shrink.
const DAILY_FULL_REWARDS := 1500
const DAILY_HALF_REWARDS := 3000

## Placeholder list. Words are matched inside names (after upper-casing).
const BLOCKED_WORDS := [
	"FUCK", "SHIT", "BITCH", "PORN", "SEX", "NIGG",
	"ANJING", "BANGSAT", "KONTOL", "MEMEK", "NGENTOT",
	"HTTP", "WWW", "DOTCOM",
]
## Extra words players can't use in their NAME (impersonation).
const BLOCKED_PLAYER_WORDS := ["ADMIN", "MODERATOR", "VICETOPIA", "OFFICIAL"]

const ERROR_TEXT := {
	"name_too_short": "Name is too short.",
	"name_too_long": "Name is too long.",
	"name_bad_chars": "Only letters and numbers are allowed.",
	"name_blocked": "That name is not allowed.",
	"device_limit": "This phone already has the maximum number of accounts (3).",
	"world_limit": "You can only create 5 new worlds per day.",
	"world_full": "That world is full (100 players).",
	"not_logged_in": "You are not logged in.",
	"too_fast": "Slow down a little!",
	"bad_request": "Something went wrong.",
	"unknown_request": "Something went wrong.",
	"dev_login_disabled": "Test login is turned off.",
	"not_in_world": "You are not in a world.",
	"too_far": "Too far away.",
	"out_of_world": "That's outside the world.",
	"no_permission": "This world is locked.",
	"unbreakable": "This can't be broken.",
	"no_item": "You don't have that item.",
	"occupied": "Something is already there.",
	"needs_ground": "Seeds need a block under them.",
	"cant_place": "That can't be placed.",
	"already_locked": "This world already has a lock.",
	"player_in_the_way": "A player is in the way.",
	"inventory_full": "Your bag is full.",
	"banned_from_world": "You are banned from this world.",
	"muted": "You are muted.",
	"muted_here": "You are muted in this world.",
	"spam_muted": "Too many messages. You are muted for a bit.",
	"duplicate": "Don't repeat the same message.",
	"no_links": "Links are not allowed in chat.",
	"bad_message": "Message is empty or too long.",
	"no_such_player": "Player not found.",
	"not_owner": "Only the world owner can do that.",
	"cant_target": "You can't do that to this player.",
	"friends_full": "Friend list is full.",
	"already_reported": "You already reported this player.",
	"dev_only": "Test tool only.",
}


static func error_text(code: String) -> String:
	return ERROR_TEXT.get(code, "Error: " + code)


static func level_for_xp(xp: int) -> int:
	return 1 + int(sqrt(xp / 20.0))


static func xp_for_level(level: int) -> int:
	return (level - 1) * (level - 1) * 20


## Links and ads are not allowed in chat.
static func has_link(text: String) -> bool:
	var re := RegEx.create_from_string("(?i)(https?://|www\\.|discord\\.gg|\\b[a-z0-9-]{2,}\\s*(\\.|dot)\\s*(com|net|org|id|gg|io|xyz|me|co|ly|link|site|shop)\\b)")
	return re.search(text) != null


## Replaces blocked words with stars.
static func mask_bad_words(text: String) -> String:
	var upper := text.to_upper()
	var out := text
	for w in BLOCKED_WORDS:
		var word := str(w)
		if word in ["HTTP", "WWW", "DOTCOM"]:
			continue
		var from := 0
		while true:
			var at := upper.find(word, from)
			if at == -1:
				break
			out = out.substr(0, at) + "*".repeat(word.length()) + out.substr(at + word.length())
			from = at + word.length()
	return out


static func normalize_world_name(raw: String) -> String:
	return raw.strip_edges().to_upper()


static func validate_world_name(name: String) -> String:
	if name.length() < WORLD_NAME_MIN:
		return "name_too_short"
	if name.length() > WORLD_NAME_MAX:
		return "name_too_long"
	if RegEx.create_from_string("^[A-Z0-9]+$").search(name) == null:
		return "name_bad_chars"
	if _has_blocked(name, BLOCKED_WORDS):
		return "name_blocked"
	return ""


static func validate_player_name(name: String) -> String:
	if name.length() < PLAYER_NAME_MIN:
		return "name_too_short"
	if name.length() > PLAYER_NAME_MAX:
		return "name_too_long"
	if RegEx.create_from_string("^[A-Za-z0-9_]+$").search(name) == null:
		return "name_bad_chars"
	var upper := name.to_upper()
	if _has_blocked(upper, BLOCKED_WORDS) or _has_blocked(upper, BLOCKED_PLAYER_WORDS):
		return "name_blocked"
	return ""


static func _has_blocked(upper: String, words: Array) -> bool:
	for w in words:
		if upper.contains(str(w)):
			return true
	return false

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
}


static func error_text(code: String) -> String:
	return ERROR_TEXT.get(code, "Error: " + code)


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

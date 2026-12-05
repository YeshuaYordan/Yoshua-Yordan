extends RefCounted
## All upgrades: names, prices and what each level does. Pure functions so tests can check them.

const LIST := {
	"carry": {"name": "BIGGER BACK", "max": 6, "base": 15, "growth": 1.7},
	"harpoon": {"name": "FAST HARPOON", "max": 6, "base": 20, "growth": 1.7},
	"swim": {"name": "SWIM SPEED", "max": 5, "base": 15, "growth": 1.8},
	"cut": {"name": "FAST KNIFE", "max": 5, "base": 25, "growth": 1.8},
	"conveyor": {"name": "CONVEYOR", "max": 1, "base": 60, "growth": 1.0},
	"turret": {"name": "AUTO HARPOON", "max": 1, "base": 80, "growth": 1.0},
	"helper": {"name": "HELPER", "max": 1, "base": 120, "growth": 1.0},
	"lake": {"name": "CROC LAKE", "max": 1, "base": 250, "growth": 1.0},
}
const ORDER := ["carry", "harpoon", "swim", "cut", "conveyor", "turret", "helper", "lake"]


static func max_level(id: String) -> int:
	return int(LIST[id]["max"])


static func price(id: String, level: int) -> int:
	var info: Dictionary = LIST[id]
	return int(round(float(info["base"]) * pow(float(info["growth"]), level)))


static func carry_max(level: int) -> int:
	return 10 + 4 * level


static func fire_cooldown(level: int) -> float:
	return 0.45 * pow(0.82, level)


static func fire_range(level: int) -> float:
	return 7.5 + 0.4 * level


static func swim_speed(level: int) -> float:
	return 4.8 * (1.0 + 0.12 * level)


static func cut_time(level: int) -> float:
	return 0.6 * pow(0.78, level)

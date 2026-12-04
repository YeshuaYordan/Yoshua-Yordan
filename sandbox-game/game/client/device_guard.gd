extends RefCounted
## Phone-side cheat checks (anti-bot layer 5). They only run on Android.
## - Auto-clickers / macro apps: they work through Android "accessibility services",
##   so we look at which ones are turned on.
## - Hooking tools (Frida, Xposed, LSPosed, Substrate): they inject code into the game,
##   which shows up in /proc/self/maps.
## - Root: looks for the "su" program. Only reported, not blocked (many honest players root).
## A determined cheater can fool phone checks, so the server still checks every action.

const KNOWN_CLICKERS := [
	"com.truedevelopersstudio.automatictap.autoclicker",
	"com.autoclicker.clicker",
	"com.auto.clicker.autoclicker",
	"com.tafayor.taptap",
	"simplehat.clicker",
	"com.jake.autoclicker",
	"com.speedautoclicker",
	"com.x0.strai.frep",
	"com.bluestacks",
]
const CLICKER_WORDS := ["autoclick", "auto_click", "clicker", "autotap", "auto_tap", "autotouch",
	"tapper", "macro", "frep", "repeattouch", "clickassist"]
const HOOK_WORDS := ["frida", "xposed", "lsposed", "edxp", "substrate", "riru", "zygisk", "gum-js"]
const SU_PATHS := ["/system/bin/su", "/system/xbin/su", "/sbin/su", "/system/sbin/su",
	"/data/local/xbin/su", "/data/local/bin/su", "/su/bin/su", "/data/adb/magisk",
	"/system/app/Superuser.apk"]


## Returns {"clicker": "<app name or empty>", "hook": bool, "root": bool}.
static func scan() -> Dictionary:
	var result := {"clicker": "", "hook": false, "root": false}
	if OS.get_name() != "Android":
		return result
	result["clicker"] = find_clicker(_enabled_accessibility_services())
	result["hook"] = maps_have_hook(_read_maps())
	for p in SU_PATHS:
		if FileAccess.file_exists(p) or DirAccess.dir_exists_absolute(p):
			result["root"] = true
			break
	return result


## "pkg/.Service:pkg2/.Service2" -> name of the first auto-clicker found, or "".
static func find_clicker(services: String) -> String:
	for entry in services.split(":", false):
		var low := entry.to_lower()
		var pkg := low.get_slice("/", 0)
		if pkg in KNOWN_CLICKERS:
			return pkg
		for w in CLICKER_WORDS:
			if low.contains(w):
				return pkg
	return ""


static func maps_have_hook(maps: String) -> bool:
	var low := maps.to_lower()
	for w in HOOK_WORDS:
		if low.contains(w):
			return true
	return false


static func _enabled_accessibility_services() -> String:
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return ""
	var activity: Variant = runtime.call("getActivity")
	if activity == null:
		return ""
	var resolver: Variant = activity.call("getContentResolver")
	var secure: Variant = JavaClassWrapper.wrap("android.provider.Settings$Secure")
	if resolver == null or secure == null:
		return ""
	var enabled: Variant = secure.call("getString", resolver, "enabled_accessibility_services")
	return str(enabled) if enabled != null else ""


static func _read_maps() -> String:
	var f := FileAccess.open("/proc/self/maps", FileAccess.READ)
	if f == null:
		return ""
	var lines := PackedStringArray()
	var n := 0
	while not f.eof_reached() and n < 50000:
		var line := f.get_line()
		if line.is_empty() and f.eof_reached():
			break
		# Only the file path part matters; keep it small.
		var slash := line.find("/")
		if slash >= 0:
			lines.append(line.substr(slash))
		n += 1
	return "\n".join(lines)

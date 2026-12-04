extends Control
## Stage 0 screen: proves the APK builds, installs and shows its version.

@onready var version_label: Label = $VersionLabel


func _ready() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "dev")
	version_label.text = "v" + version

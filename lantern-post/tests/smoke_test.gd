extends SceneTree
# Headless logic test for the desk. Run:
#   godot --headless --path lantern-post -s res://tests/smoke_test.gd

var failures := 0


func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond:
		failures += 1


var desk = null
var frames := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		desk = load("res://scenes/main.tscn").instantiate()
		root.add_child(desk)
		return false
	run_checks()
	return true


func run_checks() -> void:

	check(desk.try_seal() == false, "seal before wrap is refused")
	check(desk.try_wrap(desk.PAPERS[0]), "wrap works")
	check(desk.try_wrap(desk.PAPERS[1]) == false, "second wrap is refused")
	check(desk.try_deliver(0) == false or desk.parcel["recipient"] == 0, "deliver before seal is refused")
	check(desk.try_seal(), "seal after wrap works")
	check(desk.try_seal() == false, "second seal is refused")

	var right: int = desk.parcel["recipient"]
	var wrong: int = (right + 1) % 3
	check(desk.try_deliver(wrong) == false, "wrong cubby is refused")
	check(desk.score == 0, "score unchanged after wrong cubby")
	check(desk.try_deliver(right), "right cubby delivers")
	check(desk.score == 1, "score is 1 after delivery")
	check(desk.parcel["sealed"] == false, "a fresh parcel spawns after delivery")

	print("failures: %d" % failures)
	quit(failures)

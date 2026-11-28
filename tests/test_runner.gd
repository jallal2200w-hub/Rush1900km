extends Node
## Headless test entry point:
##   godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn


func _ready() -> void:
	var suite: Node = load("res://tests/test_suite.gd").new()
	suite.name = "TestSuite"
	# Lives next to the current scene so that scene changes do not remove it.
	get_tree().root.add_child.call_deferred(suite)

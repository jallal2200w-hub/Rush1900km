class_name Footbridge
extends Node3D
## A pedestrian bridge with stairs and, on top, a board showing a hadith and its source.
## The deck spans the whole road; pillars and stairs stand outside the guard rails.

const FONT: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")
const DECK := 6.4
const SPAN := 20.5
const BOARD_HALF := 15.0
const BOARD_LOW := 8.4
const BOARD_HIGH := 15.4
const VIEW := 1600.0
const TEXT_VIEW := 900.0


func build(hadith: Dictionary, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := Color(0.16, 0.38, 0.55)
	var concrete := Color(0.72, 0.71, 0.68)
	MeshFactory.box(tool, Vector3(-SPAN, DECK, -1.8), Vector3(SPAN, DECK + 0.7, 1.8), concrete)
	for z: float in [-1.8, 1.65]:
		MeshFactory.box(tool, Vector3(-SPAN, DECK + 1.7, z), Vector3(SPAN, DECK + 1.85, z + 0.15), steel)
		var x := -SPAN
		while x <= SPAN:
			MeshFactory.box(tool, Vector3(x, DECK + 0.7, z), Vector3(x + 0.12, DECK + 1.7, z + 0.15), steel)
			x += 1.6
	for side: float in [-1.0, 1.0]:
		var at := side * 19.6
		MeshFactory.box(tool, Vector3(at - 0.7, -0.1, -1.2), Vector3(at + 0.7, DECK, 1.2), steel)
		for step in 14:  # stairs, outside the road
			var low := 20.5 + step * 0.65
			var top := DECK - step * (DECK / 14.0)
			var left := low if side > 0.0 else -low - 0.65
			MeshFactory.box(tool, Vector3(left, top - 0.35, -1.5), Vector3(left + 0.65, top + 0.1, 1.5), concrete)
	for x: float in [-BOARD_HALF + 1.0, BOARD_HALF - 1.0]:
		MeshFactory.box(tool, Vector3(x - 0.15, DECK + 0.7, 1.3), Vector3(x + 0.15, BOARD_LOW, 1.6), steel)
	MeshFactory.box(tool, Vector3(-BOARD_HALF - 0.4, BOARD_LOW - 0.4, 1.3),
		Vector3(BOARD_HALF + 0.4, BOARD_HIGH + 0.4, 1.7), Color(0.85, 0.67, 0.28))
	var front := 1.72
	MeshFactory.quad(tool, Vector3(-BOARD_HALF, BOARD_LOW, front), Vector3(BOARD_HALF, BOARD_LOW, front),
		Vector3(BOARD_HALF, BOARD_HIGH, front), Vector3(-BOARD_HALF, BOARD_HIGH, front),
		Vector3.BACK, Color(0.02, 0.22, 0.2))
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = material
	instance.visibility_range_end = VIEW
	add_child(instance)
	_text(str(hadith.get("ar", "")), BOARD_HIGH - 1.5, 110, Color(1.0, 0.95, 0.75))
	_text(str(hadith.get("fa", "")), BOARD_HIGH - 4.0, 80, Color.WHITE)
	_text(str(hadith.get("source", "")), BOARD_LOW + 1.1, 62, Color(0.75, 0.9, 0.85))


func _text(text: String, height: float, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = FONT
	label.font_size = font_size
	# Long lines are shrunk so that they always stay inside the board.
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	label.pixel_size = minf(0.018, (BOARD_HALF * 2.0 - 2.0) / maxf(width, 1.0))
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.position = Vector3(0.0, height, 1.8)
	label.visibility_range_end = TEXT_VIEW
	add_child(label)

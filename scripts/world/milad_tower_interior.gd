class_name MiladTowerInterior
extends Node3D
## First interior pass for Milad Tower: entrance lobby, elevator core,
## restaurant level and panoramic observation deck. Geometry is procedural
## and intentionally lightweight for Android Compatibility rendering.

const GOLD := Color(0.78, 0.53, 0.22)
const FLOOR := Color(0.42, 0.39, 0.34)
const WALL := Color(0.72, 0.66, 0.56)
const DARK_GLASS := Color(0.055, 0.10, 0.14, 0.78)
const LIGHT := Color(1.0, 0.72, 0.34)


func _ready() -> void:
	_build_entrance()
	_build_lobby()
	_build_elevators()
	_build_restaurant()
	_build_observation_deck()


func _material(color: Color, emission: bool = false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.72
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		result.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if emission:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = 1.4
	return result


func _box(parent: Node3D, node_name: String, size: Vector3, at: Vector3,
		color: Color, emissive: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = _material(color, emissive)
	instance.position = at
	parent.add_child(instance)
	return instance


func _cylinder(parent: Node3D, node_name: String, radius: float, height: float,
		at: Vector3, color: Color, sides: int = 32) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	instance.mesh = mesh
	instance.material_override = _material(color)
	instance.position = at
	parent.add_child(instance)
	return instance


func _add_box_floor_collider(parent: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "WalkableFloor"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	parent.add_child(body)


func _add_cylinder_floor_collider(parent: Node3D, radius: float, height: float, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "WalkableFloor"
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	shape.position = at
	body.add_child(shape)
	parent.add_child(body)


func _build_entrance() -> void:
	var entrance := Node3D.new()
	entrance.name = "Entrance"
	add_child(entrance)
	# The entrance faces the expressway (-X) and has a broad covered approach.
	_box(entrance, "EntranceSteps", Vector3(12.0, 0.45, 13.0), Vector3(-35.0, 0.0, 0.0), FLOOR)
	_add_box_floor_collider(entrance, Vector3(12.0, 0.45, 13.0), Vector3(-35.0, 0.0, 0.0))
	_box(entrance, "EntranceCanopy", Vector3(13.0, 0.55, 11.0), Vector3(-34.0, 8.0, 0.0), BRONZE_COLOR)
	for side: float in [-1.0, 1.0]:
		_box(entrance, "EntranceColumn", Vector3(0.9, 7.4, 0.9), Vector3(-29.0, 4.0, side * 4.5), WALL)
	_left_door = _box(entrance, "LeftGlassDoor", Vector3(0.12, 4.2, 2.0), Vector3(-28.5, 2.6, -1.05), DARK_GLASS)
	_right_door = _box(entrance, "RightGlassDoor", Vector3(0.12, 4.2, 2.0), Vector3(-28.5, 2.6, 1.05), DARK_GLASS)
	_box(entrance, "EntranceSign", Vector3(5.5, 0.8, 0.18), Vector3(-28.8, 6.2, 0.0), GOLD, true)
	var sign := Label3D.new()
	sign.name = "MiladTowerSign"
	sign.text = "برج میلاد"
	sign.font_size = 64
	sign.pixel_size = 0.012
	sign.modulate = Color(1.0, 0.82, 0.48)
	sign.position = Vector3(-28.35, 6.1, 0.0)
	sign.rotation.y = -PI * 0.5
	entrance.add_child(sign)


const BRONZE_COLOR := Color(0.22, 0.16, 0.11)


var entrance_open := false
var _left_door: MeshInstance3D
var _right_door: MeshInstance3D
var elevator_cabin: Node3D
var _elevator_left_door: MeshInstance3D
var _elevator_right_door: MeshInstance3D


func open_entrance() -> void:
	if entrance_open:
		return
	entrance_open = true
	var tween := create_tween().set_parallel(true)
	if is_instance_valid(_left_door):
		tween.tween_property(_left_door, "position:z", -2.35, 0.65)
	if is_instance_valid(_right_door):
		tween.tween_property(_right_door, "position:z", 2.35, 0.65)


func close_entrance() -> void:
	if not entrance_open:
		return
	entrance_open = false
	var tween := create_tween().set_parallel(true)
	if is_instance_valid(_left_door):
		tween.tween_property(_left_door, "position:z", -1.05, 0.65)
	if is_instance_valid(_right_door):
		tween.tween_property(_right_door, "position:z", 1.05, 0.65)


func _build_lobby() -> void:
	var lobby := Node3D.new()
	lobby.name = "Lobby"
	add_child(lobby)
	_cylinder(lobby, "LobbyFloor", 24.0, 0.55, Vector3(0.0, 1.3, 0.0), FLOOR)
	_add_cylinder_floor_collider(lobby, 24.0, 0.55, Vector3(0.0, 1.3, 0.0))
	_cylinder(lobby, "LobbyCenterInlay", 8.0, 0.08, Vector3(0.0, 1.62, 0.0), GOLD)
	for i in 12:
		var angle := TAU * float(i) / 12.0
		var point := Vector3(cos(angle) * 20.0, 7.0, sin(angle) * 20.0)
		_box(lobby, "LobbyPillar", Vector3(0.8, 11.0, 0.8), point, WALL)
	_box(lobby, "ReceptionDesk", Vector3(7.0, 1.5, 2.2), Vector3(-8.0, 2.4, -12.0), BRONZE_COLOR)
	_box(lobby, "ReceptionCounter", Vector3(7.2, 0.12, 2.35), Vector3(-8.0, 3.2, -12.0), GOLD, true)
	_box(lobby, "LobbyInformationScreen", Vector3(3.0, 2.0, 0.12), Vector3(-8.0, 5.2, -13.2), DARK_GLASS, true)
	for i in 4:
		_box(lobby, "LobbyBench", Vector3(3.0, 0.45, 0.8), Vector3(11.0, 2.0, -8.0 + i * 5.0), BRONZE_COLOR)


func _build_elevators() -> void:
	var lifts := Node3D.new()
	lifts.name = "ElevatorCore"
	add_child(lifts)
	# Four slim shafts suggest the real high-speed lift bank through the tower.
	for i in 4:
		var angle := TAU * float(i) / 4.0
		var x := cos(angle) * 4.2
		var z := sin(angle) * 4.2
		# Four slim corner posts leave the shaft hollow so the moving cabin remains visible.
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_box(lifts, "ElevatorShaftPost", Vector3(0.16, 302.0, 0.16),
					Vector3(x + sx * 1.4, 151.0, z + sz * 1.4), BRONZE_COLOR)
		if i != 0:
			_box(lifts, "ElevatorDoor", Vector3(0.12, 4.2, 1.8), Vector3(x - 1.25, 3.6, z), GOLD, true)
			_box(lifts, "ElevatorDisplay", Vector3(0.12, 0.7, 0.55), Vector3(x - 1.34, 6.2, z), LIGHT, true)
	_box(lifts, "LiftLobbyHeader", Vector3(9.0, 0.35, 0.35), Vector3(0.0, 8.0, -7.0), GOLD, true)
	# A compact passenger cabin inside the first shaft, with sliding doors and a visible floor.
	elevator_cabin = Node3D.new()
	elevator_cabin.name = "PassengerElevator"
	elevator_cabin.position = Vector3(4.2, 1.8, 0.0)
	lifts.add_child(elevator_cabin)
	_box(elevator_cabin, "ElevatorFloor", Vector3(2.35, 0.28, 2.35), Vector3.ZERO, FLOOR)
	_add_box_floor_collider(elevator_cabin, Vector3(2.35, 0.28, 2.35), Vector3.ZERO)
	_box(elevator_cabin, "ElevatorCeiling", Vector3(2.35, 0.16, 2.35), Vector3(0.0, 2.35, 0.0), BRONZE_COLOR)
	_box(elevator_cabin, "ElevatorBackWall", Vector3(0.12, 2.25, 2.35), Vector3(1.12, 1.15, 0.0), BRONZE_COLOR)
	_box(elevator_cabin, "ElevatorSideWall", Vector3(2.25, 2.25, 0.12), Vector3(0.0, 1.15, -1.12), BRONZE_COLOR)
	_box(elevator_cabin, "ElevatorOtherSideWall", Vector3(2.25, 2.25, 0.12), Vector3(0.0, 1.15, 1.12), BRONZE_COLOR)
	_elevator_left_door = _box(elevator_cabin, "ElevatorLeftDoor", Vector3(0.10, 2.1, 1.12), Vector3(-1.12, 1.15, -0.58), DARK_GLASS)
	_elevator_right_door = _box(elevator_cabin, "ElevatorRightDoor", Vector3(0.10, 2.1, 1.12), Vector3(-1.12, 1.15, 0.58), DARK_GLASS)
	_box(elevator_cabin, "ElevatorControlPanel", Vector3(0.08, 0.8, 0.35), Vector3(0.98, 1.3, -0.72), GOLD, true)


func open_elevator_doors() -> void:
	_set_elevator_doors(true)


func close_elevator_doors() -> void:
	_set_elevator_doors(false)


func _set_elevator_doors(open: bool) -> void:
	var target_left := -1.65 if open else -0.58
	var target_right := 1.65 if open else 0.58
	var tween := create_tween().set_parallel(true)
	if is_instance_valid(_elevator_left_door):
		tween.tween_property(_elevator_left_door, "position:z", target_left, 0.45)
	if is_instance_valid(_elevator_right_door):
		tween.tween_property(_elevator_right_door, "position:z", target_right, 0.45)


func ride_elevator(target_y: float) -> void:
	close_elevator_doors()
	await get_tree().create_timer(0.5).timeout
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(elevator_cabin, "position:y", target_y, 3.0)
	await tween.finished
	open_elevator_doors()


func _build_restaurant() -> void:
	var restaurant := Node3D.new()
	restaurant.name = "Restaurant"
	restaurant.position.y = 292.0
	add_child(restaurant)
	_cylinder(restaurant, "RestaurantFloor", 22.0, 0.45, Vector3.ZERO, FLOOR)
	_add_cylinder_floor_collider(restaurant, 22.0, 0.45, Vector3.ZERO)
	_cylinder(restaurant, "RestaurantCenter", 5.0, 0.08, Vector3(0.0, 0.27, 0.0), GOLD)
	_add_glass_ring(restaurant, "RestaurantPanoramicGlass", 21.3, 3.8, 1.9)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var center := Vector3(cos(angle) * 11.0, 0.75, sin(angle) * 11.0)
		_cylinder(restaurant, "DiningTable", 1.25, 0.18, center, BRONZE_COLOR)
		for chair in 4:
			var a := angle + TAU * float(chair) / 4.0
			var seat := center + Vector3(cos(a) * 1.9, 0.0, sin(a) * 1.9)
			_box(restaurant, "DiningChair", Vector3(0.85, 0.85, 0.85), seat, WALL)
	_box(restaurant, "RestaurantServiceCounter", Vector3(7.0, 1.2, 1.8), Vector3(0.0, 0.8, -14.0), BRONZE_COLOR)
	_box(restaurant, "RestaurantNamePanel", Vector3(6.0, 1.0, 0.15), Vector3(0.0, 2.3, -15.0), GOLD, true)


func _build_observation_deck() -> void:
	var deck := Node3D.new()
	deck.name = "ObservationDeck"
	deck.position.y = 300.5
	add_child(deck)
	_cylinder(deck, "ObservationDeckFloor", 16.4, 0.45, Vector3.ZERO, FLOOR)
	_add_cylinder_floor_collider(deck, 16.4, 0.45, Vector3.ZERO)
	_add_glass_ring(deck, "PanoramicSafetyGlass", 16.0, 4.0, 1.7)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var point := Vector3(cos(angle) * 11.0, 0.9, sin(angle) * 11.0)
		_box(deck, "ViewingTelescope", Vector3(0.45, 1.1, 1.8), point, BRONZE_COLOR)
	_box(deck, "ObservationInformationDesk", Vector3(5.0, 1.1, 1.2), Vector3(0.0, 0.8, -7.0), BRONZE_COLOR)


func _add_glass_ring(parent: Node3D, ring_name: String, radius: float,
		height: float, center_y: float) -> void:
	var glass := _material(DARK_GLASS)
	for i in 24:
		var angle := TAU * float(i) / 24.0
		var panel := MeshInstance3D.new()
		panel.name = ring_name
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, height, radius * 0.25)
		panel.mesh = mesh
		panel.material_override = glass
		panel.position = Vector3(cos(angle) * radius, center_y, sin(angle) * radius)
		panel.rotation.y = -angle
		parent.add_child(panel)
	for i in 24:
		var angle := TAU * float(i) / 24.0
		var rail := MeshInstance3D.new()
		rail.name = ring_name + "GoldRail"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.22, 0.16, radius * 0.25)
		rail.mesh = mesh
		rail.material_override = _material(GOLD, true)
		rail.position = Vector3(cos(angle) * radius, center_y + height * 0.5, sin(angle) * radius)
		rail.rotation.y = -angle
		parent.add_child(rail)

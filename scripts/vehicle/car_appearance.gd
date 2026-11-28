class_name CarAppearance
extends Resource
## Everything that defines how a car looks. To match a photo of a real car, edit
## data/vehicles/player_car.tres (or assign a 3D model to [custom_model]).
## Coordinates: metres, front of the car is -Z, ground is Y = 0.

@export var display_name := "خودروی پیش‌فرض"

@export_group("Custom 3D model (optional)")
## A .glb/.tscn that replaces the generated car. Nodes named Wheel_FL, Wheel_FR,
## Wheel_RL and Wheel_RR are animated automatically.
@export var custom_model: PackedScene
@export var custom_model_scale := 1.0
@export var custom_model_offset := Vector3.ZERO
@export var custom_model_yaw_degrees := 0.0

@export_group("Body shape")
## Lower body cross-sections, front to rear: (z, half width, bottom y, top y).
@export var body_sections: PackedVector4Array = PackedVector4Array([
	Vector4(-2.35, 0.78, 0.40, 0.64), Vector4(-2.15, 0.93, 0.28, 0.74),
	Vector4(-1.50, 0.98, 0.26, 0.86), Vector4(-0.85, 0.96, 0.26, 0.93),
	Vector4(0.60, 0.96, 0.26, 0.98), Vector4(1.50, 0.99, 0.28, 1.05),
	Vector4(2.10, 0.96, 0.34, 1.06), Vector4(2.35, 0.86, 0.46, 0.98)])
## Cabin cross-sections, front to rear: (z, roof half width, base y, roof y).
## The first and last spans become windscreen and rear window.
@export var cabin_sections: PackedVector4Array = PackedVector4Array([
	Vector4(-0.95, 0.80, 0.88, 0.94), Vector4(-0.15, 0.66, 0.90, 1.43),
	Vector4(0.50, 0.66, 0.94, 1.48), Vector4(1.10, 0.63, 0.98, 1.39),
	Vector4(1.95, 0.74, 1.00, 1.09)])
@export var cabin_base_half_width := 0.87

@export_group("Colours")
@export var paint_color := Color(0.035, 0.045, 0.07)
@export_range(0.0, 1.0) var paint_metallic := 0.65
@export_range(0.0, 1.0) var paint_roughness := 0.28
@export var glass_color := Color(0.05, 0.08, 0.12)
@export var trim_color := Color(0.015, 0.015, 0.018)
@export var rim_color := Color(0.65, 0.68, 0.72)
@export var headlight_color := Color(0.85, 0.93, 1.0)
@export var taillight_color := Color(1.0, 0.04, 0.03)
@export var accent_color := Color(0.1, 0.55, 1.0)

@export_group("Wheels")
@export var wheel_radius := 0.37
@export var wheel_width := 0.28
@export var axle_half_width := 0.89
@export var front_axle_z := -1.48
@export var rear_axle_z := 1.48
@export_range(3, 12) var spoke_count := 5

@export_group("Details")
@export var has_spoiler := true
@export var plate_text := "۱۹۰۰"

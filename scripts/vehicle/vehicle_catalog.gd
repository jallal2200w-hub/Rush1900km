class_name VehicleCatalog
extends RefCounted
## Twenty selectable sports-car profiles. The current renderer builds original
## procedural silhouettes; licensed manufacturer meshes/logos are not included.

const CARS := [
	{"name":"لامبورگینی آونتادور","width":1.02,"length":1.08,"roof":0.78,"wheel":0.43,"spoiler":true,"spokes":10,"paint":Color(0.95,0.72,0.015)},
	{"name":"لامبورگینی هوراکان","width":0.98,"length":1.00,"roof":0.82,"wheel":0.41,"spoiler":true,"spokes":10,"paint":Color(0.02,0.72,0.28)},
	{"name":"لامبورگینی روئلتو","width":1.04,"length":1.10,"roof":0.76,"wheel":0.44,"spoiler":true,"spokes":12,"paint":Color(0.78,0.04,0.08)},
	{"name":"فراری SF90","width":1.00,"length":1.02,"roof":0.84,"wheel":0.41,"spoiler":true,"spokes":10,"paint":Color(0.72,0.015,0.025)},
	{"name":"فراری 296 GTB","width":0.98,"length":0.98,"roof":0.88,"wheel":0.40,"spoiler":false,"spokes":8,"paint":Color(0.95,0.24,0.015)},
	{"name":"مک‌لارن 720S","width":0.99,"length":1.04,"roof":0.80,"wheel":0.41,"spoiler":false,"spokes":10,"paint":Color(1.0,0.34,0.015)},
	{"name":"مک‌لارن 765LT","width":1.01,"length":1.06,"roof":0.77,"wheel":0.42,"spoiler":true,"spokes":10,"paint":Color(0.95,0.82,0.025)},
	{"name":"بوگاتی شیرون","width":1.06,"length":1.12,"roof":0.90,"wheel":0.44,"spoiler":true,"spokes":12,"paint":Color(0.015,0.12,0.62)},
	{"name":"کونیگزگ یسکو","width":1.02,"length":1.10,"roof":0.72,"wheel":0.43,"spoiler":true,"spokes":10,"paint":Color(0.88,0.88,0.92)},
	{"name":"پورشه 911 GT3 RS","width":0.98,"length":0.98,"roof":1.02,"wheel":0.40,"spoiler":true,"spokes":10,"paint":Color(0.015,0.32,0.78)},
	{"name":"نیسان GT-R","width":1.02,"length":1.04,"roof":1.10,"wheel":0.41,"spoiler":true,"spokes":10,"paint":Color(0.32,0.34,0.39)},
	{"name":"آئودی R8","width":0.99,"length":1.00,"roof":0.92,"wheel":0.40,"spoiler":false,"spokes":10,"paint":Color(0.62,0.64,0.68)},
	{"name":"مرسدس AMG GT","width":1.00,"length":1.06,"roof":0.98,"wheel":0.42,"spoiler":false,"spokes":10,"paint":Color(0.015,0.018,0.025)},
	{"name":"BMW M4","width":1.03,"length":1.02,"roof":1.08,"wheel":0.40,"spoiler":true,"spokes":10,"paint":Color(0.02,0.20,0.68)},
	{"name":"شورولت کوروت C8","width":1.02,"length":1.00,"roof":0.82,"wheel":0.42,"spoiler":true,"spokes":10,"paint":Color(0.42,0.015,0.045)},
	{"name":"فورد موستانگ شلبی","width":1.04,"length":1.08,"roof":1.12,"wheel":0.42,"spoiler":true,"spokes":8,"paint":Color(0.015,0.02,0.08)},
	{"name":"استون مارتین والکری","width":1.00,"length":1.12,"roof":0.70,"wheel":0.43,"spoiler":true,"spokes":12,"paint":Color(0.015,0.28,0.18)},
	{"name":"پاگانی هوایرا","width":0.98,"length":1.06,"roof":0.84,"wheel":0.41,"spoiler":true,"spokes":10,"paint":Color(0.52,0.54,0.58)},
	{"name":"ریماک نورا","width":1.02,"length":1.04,"roof":0.86,"wheel":0.42,"spoiler":false,"spokes":12,"paint":Color(0.22,0.015,0.48)},
	{"name":"لوتوس اویجا","width":1.00,"length":1.02,"roof":0.78,"wheel":0.41,"spoiler":true,"spokes":10,"paint":Color(0.015,0.46,0.38)}
]


static func count() -> int:
	return CARS.size()


static func car_name(index: int) -> String:
	if index < 0 or index >= CARS.size():
		return str(CARS[0].name)
	return str(CARS[index].name)


static func create_appearance(index: int, base: CarAppearance) -> CarAppearance:
	var safe_index := clampi(index, 0, CARS.size() - 1)
	var profile: Dictionary = CARS[safe_index]
	var result: CarAppearance = base.duplicate(true)
	result.display_name = str(profile.name)
	result.paint_color = profile.paint
	result.paint_metallic = 0.88
	result.paint_roughness = 0.16
	result.has_spoiler = bool(profile.spoiler)
	result.wheel_radius = float(profile.wheel)
	result.wheel_width = 0.32
	result.spoke_count = int(profile.spokes)
	var width_factor := float(profile.width)
	var length_factor := float(profile.length)
	var cabin_factor := float(profile.roof)
	var body := PackedVector4Array()
	for section: Vector4 in result.body_sections:
		body.append(Vector4(section.x * length_factor, section.y * width_factor,
			section.z, section.w))
	result.body_sections = body
	var cabin := PackedVector4Array()
	for section: Vector4 in result.cabin_sections:
		cabin.append(Vector4(section.x * length_factor, section.y * width_factor * 0.92,
			section.z, 1.0 + (section.w - 1.0) * cabin_factor))
	result.cabin_sections = cabin
	result.cabin_base_half_width *= width_factor * 0.92
	result.axle_half_width *= width_factor
	result.front_axle_z *= length_factor
	result.rear_axle_z *= length_factor
	return result

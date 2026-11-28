class_name Hadith
extends RefCounted
## Hadiths shown on the pedestrian bridges, each with its source (data/hadith.json).

const PATH := "res://data/hadith.json"

static var _items: Array = []


static func all() -> Array:
	if _items.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Array:
			_items = parsed
		else:
			push_error("Hadith data is missing or damaged: " + PATH)
	return _items


static func for_bridge(index: int) -> Dictionary:
	var items := all()
	if items.is_empty():
		return {}
	return items[posmod(index, items.size())]

class_name Persian
extends RefCounted
## Small helpers for Persian UI text.

const DIGITS := ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]


static func digits(value: Variant) -> String:
	var text := str(value)
	var result := ""
	for character in text:
		if character >= "0" and character <= "9":
			result += DIGITS[character.to_int()]
		elif character == ".":
			result += "٫"
		else:
			result += character
	return result

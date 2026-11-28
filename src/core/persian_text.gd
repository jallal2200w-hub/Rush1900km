class_name PersianText
extends RefCounted

const DIGITS := "۰۱۲۳۴۵۶۷۸۹"


static func digits(text: String) -> String:
	var result := text
	for i in 10:
		result = result.replace(str(i), DIGITS[i])
	return result


static func number(value: int) -> String:
	return digits(str(value))


## 83.46 -> "۱:۲۳٫۴"
static func time(seconds: float) -> String:
	var tenths := int(floor(maxf(seconds, 0.0) * 10.0))
	@warning_ignore("integer_division")
	var minutes := tenths / 600
	var rest := tenths % 600
	@warning_ignore("integer_division")
	var whole := rest / 10
	return digits("%d:%02d٫%d" % [minutes, whole, rest % 10])

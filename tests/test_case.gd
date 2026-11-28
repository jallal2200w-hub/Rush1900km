extends RefCounted
## Minimal assertion helper shared by the test scripts.

var passed: int = 0
var failed: int = 0


func check(condition: bool, name: String, detail: String = "") -> void:
	if condition:
		passed += 1
		print("  PASS  ", name)
	else:
		failed += 1
		print("  FAIL  ", name, "  ", detail)


func near(actual: float, expected: float, tolerance: float, name: String) -> void:
	check(absf(actual - expected) <= tolerance, name, "got %f, expected %f" % [actual, expected])


func finish(suite: String) -> int:
	print("%s: %d passed, %d failed" % [suite, passed, failed])
	return 1 if failed > 0 or passed == 0 else 0

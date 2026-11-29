extends RefCounted
# Base class of every tests/test_*.gd. Each assert records a note with the numbers involved;
# the runner prints the notes on PASS and the failed ones on FAIL.

var notes: Array[String] = []
var fails: Array[String] = []


func ok(cond: bool, label: String) -> void:
	notes.append(label)
	if not cond:
		fails.append(label)


func _fmt(v: Variant) -> String:
	if v is float and (absf(v) >= 1.0e9 or (v != 0.0 and absf(v) < 1.0e-4)):
		return String.num_scientific(v)
	if v is String and v.length() > 80:
		return "<%d chars, sha1 %s>" % [v.length(), v.sha1_text().substr(0, 8)]
	return str(v)


func eq(actual: Variant, expected: Variant, label: String) -> void:
	var good: bool = typeof(actual) == typeof(expected) and actual == expected
	if not good and (actual is int or actual is float) and (expected is int or expected is float):
		good = float(actual) == float(expected)
	notes.append("%s=%s" % [label, _fmt(actual)])
	if not good:
		fails.append("%s: got %s, want %s" % [label, _fmt(actual), _fmt(expected)])


func near(actual: float, expected: float, label: String, tol: float = 1e-9) -> void:
	var good := is_finite(actual) and absf(actual - expected) <= tol * maxf(1.0, absf(expected))
	notes.append("%s=%s" % [label, _fmt(actual)])
	if not good:
		fails.append("%s: got %s, want %s (tol %s)" % [label, _fmt(actual), _fmt(expected), str(tol)])

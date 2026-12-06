extends RefCounted

static func number(v) -> bool:
	return (v is int or v is float) and is_finite(float(v))

static func integer(v) -> bool:
	return number(v) and float(v)==floorf(float(v))

extends RefCounted

static func number(v) -> bool:
	return (v is int or v is float) and is_finite(float(v))

static func integer(v) -> bool:
	return number(v) and float(v)==floorf(float(v))

# Persistent maps use the same positive decimal identity keys as runtime lookups.
static func id_key(v) -> bool:
	return v is String and v.is_valid_int() and int(v)>0 and str(int(v))==v

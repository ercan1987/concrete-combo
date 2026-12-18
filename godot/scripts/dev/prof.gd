class_name Prof
## Einfache Zeitmessung (nur für Tests): Prof.t("name", start_usec)

static var on := false
static var acc := {}


static func t(nm: String, t0: int) -> void:
	if on:
		acc[nm] = acc.get(nm, 0) + Time.get_ticks_usec() - t0

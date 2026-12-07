class_name Format
extends RefCounted
## Display formatting for amounts, costs and timers.


## 12345 -> "12,345"
static func amount(value: int) -> String:
	var digits := str(absi(value))
	var grouped := ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + grouped


## Short, for the meters: as amount() below a million, then millions and thousand millions with
## one decimal, cut (never rounded up) and its ".0" dropped. 999999 -> "999,999",
## 1250000 -> "1.2M", 4000000 -> "4M", 12500000 -> "12.5M", 1200000000 -> "1.2B".
static func short(value: int) -> String:
	var size := absi(value)
	if size < 1000000:
		return amount(value)
	var unit := "B" if size >= 1000000000 else "M"
	var tenths := size / (100000000 if unit == "B" else 100000)
	var text := str(tenths / 10) + ("" if tenths % 10 == 0 else ".%d" % (tenths % 10))
	return ("-" if value < 0 else "") + text + unit


## Compact, where a row has little room (a build card's cost row that would not fit in full): as
## amount() below a thousand, then thousands, millions and thousand millions with one decimal,
## rounded up to the next tenth (a cost never reads cheaper than it is) and its ".0" dropped.
## 250 -> "250", 1050 -> "1.1K", 2500 -> "2.5K", 10000 -> "10K", 999999 -> "1M", 1250000 -> "1.3M".
static func compact(value: int) -> String:
	var size := absi(value)
	if size < 1000:
		return amount(value)
	var units: Array[String] = ["K", "M", "B"]
	var scale := 1000
	var tenths := 0
	var unit := 0
	while true:
		# Tenths of the unit, rounded up; at a thousand units or more (999,999 is "1M", not
		# "1,000K"), the next unit up.
		tenths = (size + scale / 10 - 1) / (scale / 10)
		if tenths < 10000 or unit == units.size() - 1:
			break
		scale *= 1000
		unit += 1
	var text := str(tenths / 10) + ("" if tenths % 10 == 0 else ".%d" % (tenths % 10))
	return ("-" if value < 0 else "") + text + units[unit]


## 75 -> "1m 15s", 4000 -> "1h 06m", 66600 -> "18h 30m", 237600 -> "2d 18h"
static func duration(seconds: int) -> String:
	var total := maxi(seconds, 0)
	if total >= 86400:
		return "%dd %02dh" % [total / 86400, (total % 86400) / 3600]
	if total >= 3600:
		return "%dh %02dm" % [total / 3600, (total % 3600) / 60]
	if total >= 60:
		return "%dm %02ds" % [total / 60, total % 60]
	return "%ds" % total


## {"metal": 150, "crystal": 20} -> "150 Metal  20 Crystal", named from the catalog.
static func cost(costs: Dictionary, catalog: Catalog) -> String:
	if costs.is_empty():
		return "Free"
	var parts := PackedStringArray()
	for res: Variant in costs:
		parts.append("%s %s" % [amount(int(costs[res])), catalog.resource_name(str(res))])
	return "  ".join(parts)

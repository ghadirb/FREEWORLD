extends RefCounted
## چند جهان آفلاین با نام جدا. هر جهان پوشهٔ ذخیرهٔ خودش و Seed خودش را دارد.
## منطق خالص (روی Array) تا بدون UI قابل آزمایش باشد؛ ذخیره‌ی فهرست در Settings انجام می‌شود.

const Settings = preload("res://scripts/client/settings.gd")
const FWConst = preload("res://scripts/core/const.gd")
const Scenarios = preload("res://scripts/shared/scenarios.gd")
const Entitlements = preload("res://scripts/client/entitlements.gd")
const Voyage = preload("res://scripts/server/voyage.gd")

const BASE_DIR := "user://worlds"
const LEGACY_DIR := "user://offline_world"
const MAX_WORLDS := 12        # سقف رایگان؛ همیشه برای همه باز می‌ماند
const PLUS_WORLDS := 24       # سقف با «اسلات جهان بیشتر» (docs/MONETIZATION.md B)
const NAME_MIN := 1
const NAME_MAX := 24


## سقف جهان‌ها: رایگان ۱۲؛ با مجوز «اسلات جهان بیشتر» ۲۴ (تا درگاه پرداخت وصل نشده برای همه باز است).
## جهان‌های بیشتر از سقف (مثلاً بعد از قفل شدن) پاک نمی‌شوند؛ فقط ساخت جهان تازه مسدود می‌شود.
static func max_worlds() -> int:
	return PLUS_WORLDS if Entitlements.more_worlds_open() else MAX_WORLDS


static func clean_name(raw: String) -> String:
	var n := raw.strip_edges().replace("\n", " ")
	if n.length() > NAME_MAX:
		n = n.substr(0, NAME_MAX)
	return n


## جهان جدید به فهرست اضافه می‌شود. خروجی: {ok, id} یا {ok:false, error}.
static func add_world(worlds: Array, raw_name: String, seed_value: int, creative: bool = false, scenario: String = "", planet: String = "") -> Dictionary:
	var n := clean_name(raw_name)
	if n.length() < NAME_MIN:
		return {"ok": false, "error": "bad_world_name"}
	if worlds.size() >= max_worlds():
		return {"ok": false, "error": "too_many_worlds"}
	for w in worlds:
		if str(w["name"]).to_lower() == n.to_lower():
			return {"ok": false, "error": "world_name_taken"}
	if scenario != "":
		if not Scenarios.has(scenario):
			return {"ok": false, "error": "bad_world_name"}
		if not Entitlements.is_unlocked(scenario):
			return {"ok": false, "error": "locked_world"}
		# جهان آماده: Seed و حالت از تعریف سناریو می‌آید (حالت خلاقانه را تیک کاربر هم می‌تواند روشن کند).
		seed_value = int(Scenarios.def(scenario)["seed"])
		creative = creative or bool(Scenarios.def(scenario)["creative"])
	var id := _new_id(worlds)
	var w := {"id": id, "name": n, "seed": seed_value, "creative": creative}
	if scenario != "":
		w["scenario"] = scenario
	elif planet != "" and planet != "temperate" and FWConst.CLIMATES.has(planet):
		w["planet"] = planet   # سیارهٔ ساختنی: اقلیم دلخواه برای جهان بدون سناریو
	worlds.append(w)
	return {"ok": true, "id": id}


## سفر سیاره‌ای: آیا جهان مقصد (جهان آمادهٔ آن سیاره) وجود دارد یا می‌شود ساخت؟ خالی = بله.
static func voyage_target_error(worlds: Array, scenario: String) -> String:
	if not Scenarios.has(scenario):
		return "bad_request"
	if not Entitlements.is_unlocked(scenario):
		return "locked_world"
	if not find_scenario_world(worlds, scenario).is_empty():
		return ""
	if worlds.size() >= max_worlds():
		return "too_many_worlds"
	return ""


## مقصد سفر (docs/VOYAGE.md، docs/ROCKET_BUILD.md) را به جهان واقعی گره می‌زند.
## خروجی: {error: "" یا کد خطا، world: جهان موجود (خالی = باید ساخته شود)، scenario، planet، name_key}.
## «همین جهان نبودن» و سقف جهان‌ها پیش از پرداخت هزینهٔ پرتاب سنجیده می‌شود تا بار مسافر گم نشود.
static func resolve_voyage(worlds: Array, dest: String, current_id: String) -> Dictionary:
	var kind := Voyage.dest_kind(dest)
	var res := {"error": "bad_request", "world": {}, "scenario": "", "planet": "", "name_key": ""}
	if kind == "ready":
		var sid := str(FWConst.VOYAGE_DESTS[dest])
		var w: Dictionary = find_scenario_world(worlds, sid)
		res["scenario"] = sid
		res["name_key"] = "planet_" + dest
		res["world"] = w
		res["error"] = voyage_target_error(worlds, sid)
		if res["error"] == "" and not w.is_empty() and str(w["id"]) == current_id:
			res["error"] = "voyage_same"
	elif kind == "planet":
		var c := dest.trim_prefix(FWConst.VOYAGE_PLANET_PREFIX)
		var want := "" if c == "temperate" else c
		res["planet"] = want
		res["name_key"] = FWConst.planet_key(c)
		var found: Dictionary = {}
		var here := false
		for w in worlds:
			if str(w.get("scenario", "")) == "" and str(w.get("planet", "")) == want:
				if str(w["id"]) == current_id:
					here = true
				elif found.is_empty():
					found = w
		res["world"] = found
		if not found.is_empty():
			res["error"] = ""
		elif here:
			res["error"] = "voyage_same"
		elif worlds.size() >= max_worlds():
			res["error"] = "too_many_worlds"
		else:
			res["error"] = ""
	elif kind == "world":
		var w2: Dictionary = find(worlds, dest.trim_prefix(FWConst.VOYAGE_WORLD_PREFIX))
		res["world"] = w2
		if w2.is_empty():
			res["error"] = "bad_request"
		elif str(w2["id"]) == current_id:
			res["error"] = "voyage_same"
		else:
			res["error"] = ""
	return res


static func _new_id(worlds: Array) -> String:
	var i := 1
	while true:
		var cand := "w%d" % i
		var used := false
		for w in worlds:
			if str(w["id"]) == cand:
				used = true
				break
		if not used:
			return cand
		i += 1
	return ""


static func find(worlds: Array, id: String) -> Dictionary:
	for w in worlds:
		if str(w["id"]) == id:
			return w
	return {}


static func find_by_name(worlds: Array, name: String) -> Dictionary:
	for w in worlds:
		if str(w["name"]).to_lower() == name.to_lower():
			return w
	return {}


## آخرین جهانی که از این جهان آماده ساخته شده (خالی اگر نیست).
static func find_scenario_world(worlds: Array, scenario: String) -> Dictionary:
	for i in range(worlds.size() - 1, -1, -1):
		if str(worlds[i].get("scenario", "")) == scenario:
			return worlds[i]
	return {}


## نام یکتا بر پایهٔ base: «نام»، «نام ۲»، «نام ۳» …
static func unique_name(worlds: Array, base: String) -> String:
	var b := clean_name(base)
	var n := b
	var k := 2
	while not find_by_name(worlds, n).is_empty():
		var suffix := " %d" % k
		n = b.substr(0, NAME_MAX - suffix.length()) + suffix
		k += 1
	return n


static func remove_world(worlds: Array, id: String) -> bool:
	for i in worlds.size():
		if str(worlds[i]["id"]) == id:
			worlds.remove_at(i)
			return true
	return false


static func data_dir(w: Dictionary) -> String:
	return str(w.get("dir", "%s/%s" % [BASE_DIR, str(w["id"])]))


## پاک‌کردن فایل‌های یک جهان (فقط فایل‌های همان پوشه).
static func erase_files(w: Dictionary) -> void:
	var d := data_dir(w)
	var dir := DirAccess.open(d)
	if dir != null:
		for f in dir.get_files():
			dir.remove(f)
		DirAccess.remove_absolute(d)


# ---------------- ذخیرهٔ فهرست در Settings ----------------

static func load_worlds() -> Array:
	var raw = Settings.get_value("worlds", [])
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for w in raw:
			if typeof(w) == TYPE_DICTIONARY and w.has("id") and w.has("name") and w.has("seed"):
				out.append(w)
	if out.is_empty():
		out = _migrate_legacy()
	return out


## ذخیرهٔ قدیمی (یک جهان در user://offline_world) به‌صورت جهان «جهان من» حفظ می‌شود.
static func _migrate_legacy() -> Array:
	var out: Array = []
	var legacy_seed := int(Settings.get_value("local_seed", 0))
	if legacy_seed != 0 and DirAccess.dir_exists_absolute(LEGACY_DIR):
		out.append({"id": "w1", "name": "جهان من", "seed": legacy_seed, "dir": LEGACY_DIR})
		save_worlds(out)
		Settings.set_value("current_world", "w1")
	return out


static func save_worlds(worlds: Array) -> void:
	Settings.set_value("worlds", worlds)


static func current_id(worlds: Array) -> String:
	var id := str(Settings.get_value("current_world", ""))
	if not find(worlds, id).is_empty():
		return id
	return str(worlds[0]["id"]) if not worlds.is_empty() else ""


static func set_current(id: String) -> void:
	Settings.set_value("current_world", id)

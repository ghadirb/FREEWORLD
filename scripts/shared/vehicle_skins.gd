extends RefCounted
## ظاهر وسایل نقلیه (مرحلهٔ A2 از docs/MONETIZATION.md): فقط رنگ ماشین، قایق و اسب؛ هیچ اثری روی سرعت، قدرت یا اقتصاد ندارد.
## داده‌محور مثل Cosmetics: هر ظاهر یک شناسه، وسیله و رنگ دارد؛ اگر در یک «بستهٔ ظاهر وسیله» باشد شناسهٔ بسته را هم دارد.
## ظاهرهای بدون بسته رایگان‌اند. قفل‌بازی در Entitlements است؛ این‌جا فقط داده و منطق خالص.
## ظاهر ذخیره‌شده: {car, boat, horse} ← شناسهٔ ظاهر. ناشناخته یا وسیلهٔ اشتباه به پیش‌فرض برمی‌گردد.
## متن‌ها در Loc: skin_<id>، veh_<vehicle>، vpack_<pack>.

const VEHICLES := ["car", "boat", "horse", "train"]

## color = رنگ اصلی (رنگ بدنه / چوب / پوست / لوکوموتیو)، accent = رنگ دوم (لبهٔ قایق / یال و پای اسب / واگن‌های قطار).
const ITEMS := [
	{"id": "car_red", "vehicle": "car", "color": "c0392b"},
	{"id": "car_blue", "vehicle": "car", "color": "2f6fd0"},
	{"id": "car_yellow", "vehicle": "car", "color": "e6b422"},
	{"id": "car_flame", "vehicle": "car", "color": "ff5a1f", "pack": "racer"},
	{"id": "car_neon", "vehicle": "car", "color": "3dffb0", "pack": "racer"},
	{"id": "car_black", "vehicle": "car", "color": "1d1d24", "pack": "racer"},
	{"id": "boat_wood", "vehicle": "boat", "color": "8a5a35", "accent": "5e3b22"},
	{"id": "boat_white", "vehicle": "boat", "color": "e8eef2", "accent": "9fb0bd"},
	{"id": "boat_pirate", "vehicle": "boat", "color": "2b2b33", "accent": "7a1f1f", "pack": "racer"},
	{"id": "boat_royal", "vehicle": "boat", "color": "2a4fa0", "accent": "e8c24a", "pack": "racer"},
	{"id": "train_classic", "vehicle": "train", "color": "b3392f", "accent": "3d6ea8"},
	{"id": "train_green", "vehicle": "train", "color": "2f7d4a", "accent": "e6e0cf"},
	{"id": "train_express", "vehicle": "train", "color": "1d1d24", "accent": "e8c24a", "pack": "racer"},
	{"id": "train_neon", "vehicle": "train", "color": "17b8d8", "accent": "3dffb0", "pack": "racer"},
	{"id": "horse_brown", "vehicle": "horse", "color": "8b5a2b", "accent": "3b2412"},
	{"id": "horse_white", "vehicle": "horse", "color": "f1eee6", "accent": "b8b2a4"},
	{"id": "horse_black", "vehicle": "horse", "color": "26262c", "accent": "0e0e12", "pack": "racer"},
	{"id": "horse_golden", "vehicle": "horse", "color": "d9a93a", "accent": "8a5f12", "pack": "racer"},
]
const PACKS := ["racer"]
const DEFAULTS := {"car": "car_red", "boat": "boat_wood", "horse": "horse_brown", "train": "train_classic"}


static func item(id: String) -> Dictionary:
	for it in ITEMS:
		if str(it["id"]) == id:
			return it
	return {}


static func has(id: String) -> bool:
	return not item(id).is_empty()


static func ids() -> Array:
	var out: Array = []
	for it in ITEMS:
		out.append(str(it["id"]))
	return out


static func items_for(vehicle: String) -> Array:
	var out: Array = []
	for it in ITEMS:
		if str(it["vehicle"]) == vehicle:
			out.append(it)
	return out


## شناسهٔ بستهٔ یک ظاهر؛ خالی = رایگان.
static func pack_of(id: String) -> String:
	return str(item(id).get("pack", ""))


static func is_premium(id: String) -> bool:
	return pack_of(id) != ""


static func items_in_pack(pack: String) -> Array:
	var out: Array = []
	for it in ITEMS:
		if str(it.get("pack", "")) == pack:
			out.append(str(it["id"]))
	return out


static func default_look() -> Dictionary:
	return DEFAULTS.duplicate()


## ظاهر دلخواه (مثلاً از فایل تنظیمات) را ایمن می‌کند: ناشناخته یا برای وسیلهٔ اشتباه ← پیش‌فرض.
static func sanitize(raw: Variant) -> Dictionary:
	var out := default_look()
	if raw is Dictionary:
		for v in VEHICLES:
			var id: String = str(raw.get(v, ""))
			if has(id) and str(item(id)["vehicle"]) == v:
				out[v] = id
	return out


## پوشیدن یک ظاهر. unlocked(id) -> bool تعیین می‌کند باز است یا نه. خروجی: {ok, look} یا {ok:false, error}.
static func equip(look: Dictionary, id: String, unlocked: Callable) -> Dictionary:
	if not has(id):
		return {"ok": false, "error": "bad_item"}
	if not bool(unlocked.call(id)):
		return {"ok": false, "error": "locked_item"}
	var out: Dictionary = sanitize(look)
	out[str(item(id)["vehicle"])] = id
	return {"ok": true, "look": out}


## رنگ‌های یک وسیله برای ساخت مش: {color, accent}. accent اگر تعریف نشده باشد همان تیره‌شدهٔ color است.
static func colors(look: Dictionary, vehicle: String) -> Dictionary:
	var it: Dictionary = item(str(sanitize(look)[vehicle]))
	var c := Color(str(it.get("color", "ffffff")))
	var a := Color(str(it["accent"])) if it.has("accent") else c.darkened(0.3)
	return {"color": c, "accent": a}


static func label_key(id: String) -> String:
	return "skin_" + id

extends RefCounted
## کمد لباس (مرحلهٔ A از docs/MONETIZATION.md): فقط ظاهر شخصیت؛ هیچ اثری روی بازی، قدرت یا اقتصاد ندارد.
## داده‌محور: هر قلم یک شناسه، جایگاه (slot)، و اگر در یک «بستهٔ استایل» باشد شناسهٔ بسته را دارد.
## قلم‌های بدون بسته رایگان‌اند؛ قلم‌های داخل بسته «ویژه»‌اند و بعد از اتصال درگاه پرداخت با خرید بسته باز می‌شوند
## (قفل‌بازی در Entitlements است، این‌جا فقط داده و منطق خالص). متن‌ها در Loc: cos_<id>، cos_slot_<slot>، style_<pack>.
## ظاهر ذخیره‌شده: {shirt, hat, cape} ← شناسهٔ قلم. ناشناخته یا جایگاه اشتباه به پیش‌فرض برمی‌گردد.

const SLOTS := ["shirt", "hat", "cape"]
const AUTO := "shirt_auto"   # پیراهن پیش‌فرض: رنگ از نام بازیکن (مثل قبل)

const ITEMS := [
	{"id": "shirt_auto", "slot": "shirt"},
	{"id": "shirt_red", "slot": "shirt", "color": "d94a4a"},
	{"id": "shirt_blue", "slot": "shirt", "color": "3f7fd9"},
	{"id": "shirt_gold", "slot": "shirt", "color": "e8c24a", "pack": "royal"},
	{"id": "shirt_purple", "slot": "shirt", "color": "6a3fb5", "pack": "wizard"},
	{"id": "shirt_neon", "slot": "shirt", "color": "3dffb0", "pack": "neon"},
	{"id": "hat_none", "slot": "hat"},
	{"id": "hat_cap", "slot": "hat"},
	{"id": "hat_crown", "slot": "hat", "pack": "royal"},
	{"id": "hat_wizard", "slot": "hat", "pack": "wizard"},
	{"id": "hat_helmet", "slot": "hat", "pack": "neon"},
	{"id": "cape_none", "slot": "cape"},
	{"id": "cape_blue", "slot": "cape", "color": "3f6fb8"},
	{"id": "cape_royal", "slot": "cape", "color": "a3262e", "pack": "royal"},
	{"id": "cape_wizard", "slot": "cape", "color": "4b2a8a", "pack": "wizard"},
	{"id": "cape_neon", "slot": "cape", "color": "17b8d8", "pack": "neon"},
]
const PACKS := ["royal", "wizard", "neon"]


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


static func items_in_slot(slot: String) -> Array:
	var out: Array = []
	for it in ITEMS:
		if str(it["slot"]) == slot:
			out.append(it)
	return out


## شناسهٔ بستهٔ استایل یک قلم؛ خالی = رایگان.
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
	return {"shirt": AUTO, "hat": "hat_none", "cape": "cape_none"}


## ظاهر دلخواه (مثلاً از فایل تنظیمات) را ایمن می‌کند: قلم ناشناخته یا در جایگاه اشتباه ← پیش‌فرض.
static func sanitize(raw: Variant) -> Dictionary:
	var out := default_look()
	if raw is Dictionary:
		for slot in SLOTS:
			var id: String = str(raw.get(slot, ""))
			if has(id) and str(item(id)["slot"]) == slot:
				out[slot] = id
	return out


## پوشیدن یک قلم. unlocked(id) -> bool تعیین می‌کند باز است یا نه. خروجی: {ok, look} یا {ok:false, error}.
static func equip(look: Dictionary, id: String, unlocked: Callable) -> Dictionary:
	if not has(id):
		return {"ok": false, "error": "bad_item"}
	if not bool(unlocked.call(id)):
		return {"ok": false, "error": "locked_item"}
	var out: Dictionary = sanitize(look)
	out[str(item(id)["slot"])] = id
	return {"ok": true, "look": out}


## رنگ پیراهن؛ برای «خودکار» همان رنگ پیش‌فرض (fallback).
static func shirt_color(look: Dictionary, fallback: Color) -> Color:
	var it: Dictionary = item(str(sanitize(look)["shirt"]))
	return Color(str(it["color"])) if it.has("color") else fallback


## کلاه و شنل را به مش شخصیت اضافه می‌کند (جعبه‌های low-poly). mb باید add_box(مرکز، اندازه، رنگ) داشته باشد.
static func add_parts(mb, look: Dictionary) -> void:
	var l: Dictionary = sanitize(look)
	match str(l["hat"]):
		"hat_cap":
			mb.add_box(Vector3(0, 2.0, 0), Vector3(0.44, 0.1, 0.44), Color("2f6fd0"))
			mb.add_box(Vector3(0, 1.96, 0.27), Vector3(0.3, 0.05, 0.2), Color("245aa8"))
		"hat_crown":
			mb.add_box(Vector3(0, 2.0, 0), Vector3(0.44, 0.14, 0.44), Color("f2c230"))
			mb.add_box(Vector3(-0.15, 2.13, 0), Vector3(0.08, 0.14, 0.08), Color("f2c230"))
			mb.add_box(Vector3(0, 2.16, 0), Vector3(0.08, 0.2, 0.08), Color("f2c230"))
			mb.add_box(Vector3(0.15, 2.13, 0), Vector3(0.08, 0.14, 0.08), Color("f2c230"))
		"hat_wizard":
			mb.add_box(Vector3(0, 1.99, 0), Vector3(0.7, 0.05, 0.7), Color("4b2a8a"))
			mb.add_box(Vector3(0, 2.17, 0), Vector3(0.42, 0.3, 0.42), Color("5b34a8"))
			mb.add_box(Vector3(0, 2.42, 0), Vector3(0.26, 0.28, 0.26), Color("5b34a8"))
			mb.add_box(Vector3(0, 2.64, 0), Vector3(0.12, 0.22, 0.12), Color("ffd24a"))
		"hat_helmet":
			mb.add_box(Vector3(0, 1.93, 0), Vector3(0.5, 0.3, 0.5), Color("b9c4d6"))
			mb.add_box(Vector3(0, 2.14, -0.02), Vector3(0.1, 0.14, 0.4), Color("17b8d8"))
	var cape_id: String = str(l["cape"])
	if cape_id != "cape_none":
		var col := Color(str(item(cape_id).get("color", "3f6fb8")))
		mb.add_box(Vector3(0, 1.0, -0.23), Vector3(0.58, 0.95, 0.06), col)
		mb.add_box(Vector3(0, 1.5, -0.2), Vector3(0.66, 0.1, 0.1), col.lightened(0.2))


## نام ملی گزینه برای برچسب‌ها (Loc.t("cos_" + id)).
static func label_key(id: String) -> String:
	return "cos_" + id

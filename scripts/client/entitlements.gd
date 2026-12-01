extends RefCounted
## مجوز باز بودن جهان‌های ویژه (پولی). تا وقتی درگاه پرداخت (بازار/مایکت) وصل نشده PAYMENTS_ENABLED خاموش است
## و همهٔ جهان‌ها باز می‌مانند تا کسی بدون راه خرید قفل نماند. بعد از اتصال درگاه فقط کافی است
## PAYMENTS_ENABLED را روشن کنید و پس از تأیید خرید unlock(id) را صدا بزنید. جهان‌های رایگان همیشه باز هستند.

const Settings = preload("res://scripts/client/settings.gd")
const StoreInfo = preload("res://scripts/client/store_info.gd")
const Scenarios = preload("res://scripts/shared/scenarios.gd")
const Packs = preload("res://scripts/shared/blueprint_packs.gd")
const Cosmetics = preload("res://scripts/shared/cosmetics.gd")
const VehicleSkins = preload("res://scripts/shared/vehicle_skins.gd")

const PAYMENTS_ENABLED := false
## پرداخت فقط وقتی روشن است که خروجی فروشگاهی (مایکت/بازار) با پلاگین پرداخت ساخته شده باشد؛ در بقیهٔ خروجی‌ها همه‌چیز باز می‌ماند.
static func payments_on() -> bool:
	return PAYMENTS_ENABLED or StoreInfo.available()


const KEY := "unlocked_worlds"
const PACK_KEY := "unlocked_packs"
const STYLE_KEY := "unlocked_styles"
const FLAG_KEY := "purchase_flags"
const VPACK_KEY := "unlocked_vehicle_packs"


static func is_unlocked(id: String) -> bool:
	if id == "" or not Scenarios.is_premium(id):
		return true
	if not payments_on():
		return true
	var v = Settings.get_value(KEY, [])
	return typeof(v) == TYPE_ARRAY and (v as Array).has(id)


## فقط پس از تأیید خرید در درگاه صدا زده شود.
static func unlock(id: String) -> void:
	if not Scenarios.has(id):
		return
	var v = Settings.get_value(KEY, [])
	var arr: Array = v if typeof(v) == TYPE_ARRAY else []
	if not arr.has(id):
		arr.append(id)
		Settings.set_value(KEY, arr)


## بستهٔ طرح‌ها (قلعه، روستا، شهرک): همان قاعدهٔ جهان‌ها؛ تا درگاه پرداخت وصل نشده همه باز است.
static func pack_unlocked(id: String) -> bool:
	if not Packs.is_premium(id) or not payments_on():
		return true
	var v = Settings.get_value(PACK_KEY, [])
	return typeof(v) == TYPE_ARRAY and (v as Array).has(id)


## فقط پس از تأیید خرید در درگاه صدا زده شود.
static func unlock_pack(id: String) -> void:
	if Packs.pack(id).is_empty():
		return
	var v = Settings.get_value(PACK_KEY, [])
	var arr: Array = v if typeof(v) == TYPE_ARRAY else []
	if not arr.has(id):
		arr.append(id)
		Settings.set_value(PACK_KEY, arr)


# ---- «دارد/ندارد» واقعی (بدون در نظر گرفتن PAYMENTS_ENABLED): برای فروشگاه، بازیابی خرید و آزمون ----

static func _list(key: String) -> Array:
	var v = Settings.get_value(key, [])
	return (v as Array).duplicate() if typeof(v) == TYPE_ARRAY else []


static func _remove(key: String, id: String) -> void:
	var arr: Array = _list(key)
	if arr.has(id):
		arr.erase(id)
		Settings.set_value(key, arr)


static func _add(key: String, id: String) -> void:
	var arr: Array = _list(key)
	if not arr.has(id):
		arr.append(id)
		Settings.set_value(key, arr)


static func world_owned(id: String) -> bool:
	return _list(KEY).has(id)


static func pack_owned(id: String) -> bool:
	return _list(PACK_KEY).has(id)


static func style_owned(id: String) -> bool:
	return _list(STYLE_KEY).has(id)


static func flag_owned(id: String) -> bool:
	return _list(FLAG_KEY).has(id)


## فقط پس از تأیید خرید در درگاه صدا زده شود.
static func unlock_style(id: String) -> void:
	if Cosmetics.PACKS.has(id):
		_add(STYLE_KEY, id)


static func set_flag(id: String) -> void:
	if id != "":
		_add(FLAG_KEY, id)


## بستهٔ استایل (royal/wizard/neon): تا درگاه پرداخت وصل نشده همه باز است (مثل جهان‌ها و بستهٔ طرح‌ها).
static func style_unlocked(id: String) -> bool:
	if not Cosmetics.PACKS.has(id) or not payments_on():
		return true
	return style_owned(id)


## قلم کمد لباس: رایگان‌ها همیشه باز؛ قلم‌های بسته‌دار با باز بودن بستهٔ استایلشان.
static func item_unlocked(item_id: String) -> bool:
	var pk: String = Cosmetics.pack_of(item_id)
	return pk == "" or style_unlocked(pk)


# ---- ظاهر وسایل نقلیه (A2): همان قاعدهٔ بستهٔ استایل ----

static func vpack_owned(id: String) -> bool:
	return _list(VPACK_KEY).has(id)


## فقط پس از تأیید خرید در درگاه صدا زده شود.
static func unlock_vpack(id: String) -> void:
	if VehicleSkins.PACKS.has(id):
		_add(VPACK_KEY, id)


## بستهٔ ظاهر وسیله: تا درگاه پرداخت وصل نشده همه باز است.
static func vpack_unlocked(id: String) -> bool:
	if not VehicleSkins.PACKS.has(id) or not payments_on():
		return true
	return vpack_owned(id)


## ظاهر وسیله: رایگان‌ها همیشه باز؛ بسته‌دار با باز بودن بستهٔ خودش.
static func skin_unlocked(skin_id: String) -> bool:
	var pk: String = VehicleSkins.pack_of(skin_id)
	return pk == "" or vpack_unlocked(pk)


# ---- اسلات‌های بیشتر (B) ----

const MORE_WORLDS := "more_worlds"


## ظرفیت جهان بیشتر: با خرید، یا تا درگاه پرداخت وصل نشده برای همه.
static func more_worlds_open() -> bool:
	return not payments_on() or flag_owned(MORE_WORLDS)


# ---- ابزار ساخت حرفه‌ای (B2): جعبهٔ کپی/چسباندن/پر کردن ۳۲ به‌جای ۱۶ ----

const PRO_BUILD := "pro_build"


## مجاز بودن ابزار حرفه‌ای: با خرید، یا تا درگاه پرداخت وصل نشده برای همه. جعبهٔ ۱۶ همیشه رایگان می‌ماند.
static func pro_build_open() -> bool:
	return not payments_on() or flag_owned(PRO_BUILD)

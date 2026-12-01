extends RefCounted
## لایهٔ خرید (مرحلهٔ A/C از docs/MONETIZATION.md). بازی فقط این‌جا را می‌شناسد؛ فروشگاه واقعی (کافه‌بازار، مایکت، Google Play، ...)
## بعداً فقط یک «درگاه» (Callable) است که با شناسهٔ محصول صدا زده می‌شود و true/false برمی‌گرداند. تا وقتی
## Entitlements.PAYMENTS_ENABLED خاموش است همهٔ محتوا باز است و خریدی انجام نمی‌شود.
## هر محصول یک «حق استفاده» (entitlement) است، نه اثر بازی: kind = pack (بستهٔ طرح) | style (بستهٔ ظاهر شخصیت) | vpack (بستهٔ ظاهر وسایل نقلیه) | world (جهان ویژه) | flag.

const Entitlements = preload("res://scripts/client/entitlements.gd")
const Scenarios = preload("res://scripts/shared/scenarios.gd")
const Packs = preload("res://scripts/shared/blueprint_packs.gd")
const Cosmetics = preload("res://scripts/shared/cosmetics.gd")
const VehicleSkins = preload("res://scripts/shared/vehicle_skins.gd")

const AD_FREE := "ads_free"

## محصولاتی که تا وقتی ویژگی‌شان در بازی نیست در فروشگاه واقعی فروخته نمی‌شوند («بدون تبلیغ» تا آمدن ویدیوی پاداشی بی‌اثر است).
const NOT_FOR_SALE_YET := ["ads_free"]


static func for_sale() -> Array:
	var out: Array = []
	for pid in products():
		if not NOT_FOR_SALE_YET.has(str(pid)):
			out.append(str(pid))
	out.sort()
	return out

## درگاه فروشگاه واقعی (مرحلهٔ C): Callable(product_id) -> bool. تا وصل نشده خالی است و خرید با no_gateway رد می‌شود.
static var store_gateway: Callable = Callable()
## فهرست شناسهٔ محصول‌هایی که فروشگاه واقعی می‌گوید کاربر دارد (برای restore). Callable() -> Array؛ تا وصل نشده خالی.
static var store_owned_lister: Callable = Callable()


static func store_owned_ids() -> Array:
	if not store_owned_lister.is_valid():
		return []
	var r = store_owned_lister.call()
	return r if r is Array else []


## همهٔ محصول‌ها: {شناسهٔ محصول: {kind, ref}}؛ از بسته‌ها و جهان‌های ویژهٔ موجود ساخته می‌شود تا با افزودن محتوا خودکار به‌روز شود.
static func products() -> Dictionary:
	var out: Dictionary = {}
	for pid in Packs.ids():
		if Packs.is_premium(str(pid)):
			out["pack_" + str(pid)] = {"kind": "pack", "ref": str(pid)}
	for sid in Cosmetics.PACKS:
		out["style_" + str(sid)] = {"kind": "style", "ref": str(sid)}
	for vid in VehicleSkins.PACKS:
		out["vpack_" + str(vid)] = {"kind": "vpack", "ref": str(vid)}
	for wid in Scenarios.ids():
		if Scenarios.is_premium(str(wid)):
			out["world_" + str(wid)] = {"kind": "world", "ref": str(wid)}
	out[AD_FREE] = {"kind": "flag", "ref": AD_FREE}
	out["slots_worlds"] = {"kind": "flag", "ref": Entitlements.MORE_WORLDS}
	out["pro_build"] = {"kind": "flag", "ref": Entitlements.PRO_BUILD}
	return out


static func has(product_id: String) -> bool:
	return products().has(product_id)


static func owned(product_id: String) -> bool:
	var p: Dictionary = products().get(product_id, {})
	if p.is_empty():
		return false
	var ref := str(p["ref"])
	match str(p["kind"]):
		"pack":
			return Entitlements.pack_owned(ref)
		"style":
			return Entitlements.style_owned(ref)
		"vpack":
			return Entitlements.vpack_owned(ref)
		"world":
			return Entitlements.world_owned(ref)
		"flag":
			return Entitlements.flag_owned(ref)
	return false


## حق استفاده را اعمال می‌کند (فقط پس از تأیید پرداخت درگاه، یا بازیابی خریدهای قبلی).
static func grant(product_id: String) -> bool:
	var p: Dictionary = products().get(product_id, {})
	if p.is_empty():
		return false
	var ref := str(p["ref"])
	match str(p["kind"]):
		"pack":
			Entitlements.unlock_pack(ref)
		"style":
			Entitlements.unlock_style(ref)
		"vpack":
			Entitlements.unlock_vpack(ref)
		"world":
			Entitlements.unlock(ref)
		"flag":
			Entitlements.set_flag(ref)
	return owned(product_id)


## خرید با درگاه: gateway.call(product_id) -> bool (true = پرداخت تأیید شد). خروجی: {ok} یا {ok:false, error}.
## خطاها: bad_product | already_owned | payments_off | no_gateway | payment_failed.
static func buy(product_id: String, gateway: Callable, payments_enabled: bool = Entitlements.payments_on()) -> Dictionary:
	if not has(product_id):
		return {"ok": false, "error": "bad_product"}
	if owned(product_id):
		return {"ok": false, "error": "already_owned"}
	if not payments_enabled:
		return {"ok": false, "error": "payments_off"}
	if not gateway.is_valid():
		return {"ok": false, "error": "no_gateway"}
	if not bool(gateway.call(product_id)):
		return {"ok": false, "error": "payment_failed"}
	return {"ok": grant(product_id)}


## بازیابی خریدها (مثلاً پس از نصب دوباره): فهرست شناسهٔ محصول‌های خریداری‌شدهٔ فروشگاه را اعمال می‌کند؛ ناشناخته‌ها نادیده گرفته می‌شوند.
static func restore(product_ids: Array) -> int:
	var n := 0
	for pid in product_ids:
		if has(str(pid)) and grant(str(pid)):
			n += 1
	return n


## قیمت‌های گزارش‌شده از فروشگاه واقعی: {شناسهٔ محصول: "متن قیمت"}؛ فقط برای نمایش (قیمت اصلی در پنل فروشگاه است).
static var store_prices: Dictionary = {}


## حق استفادهٔ محصول را برمی‌دارد (مثلاً پس از عودت وجه در فروشگاه).
static func revoke(product_id: String) -> bool:
	var p: Dictionary = products().get(product_id, {})
	if p.is_empty():
		return false
	var ref := str(p["ref"])
	match str(p["kind"]):
		"pack":
			Entitlements._remove(Entitlements.PACK_KEY, ref)
		"style":
			Entitlements._remove(Entitlements.STYLE_KEY, ref)
		"vpack":
			Entitlements._remove(Entitlements.VPACK_KEY, ref)
		"world":
			Entitlements._remove(Entitlements.KEY, ref)
		"flag":
			Entitlements._remove(Entitlements.FLAG_KEY, ref)
	return not owned(product_id)


## هم‌گام‌سازی با فهرست «معتبر» فروشگاه (فقط پس از پاسخ موفق فروشگاه صدا زده شود): خریدهای فروشگاه اعمال و
## موردهایی که فروشگاه دیگر نمی‌شناسد (عودت وجه) برداشته می‌شوند. خروجی: {granted, revoked}.
static func sync_with_store(owned_ids: Array) -> Dictionary:
	var granted := 0
	var revoked := 0
	var ids: Array = []
	for i in owned_ids:
		ids.append(str(i))
	for pid in products():
		var has_it: bool = ids.has(str(pid))
		if has_it and not owned(str(pid)):
			if grant(str(pid)):
				granted += 1
		elif not has_it and owned(str(pid)):
			if revoke(str(pid)):
				revoked += 1
	return {"granted": granted, "revoked": revoked}

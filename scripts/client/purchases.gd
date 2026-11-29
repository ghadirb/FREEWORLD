extends RefCounted
## لایهٔ خرید (مرحلهٔ A/C از docs/MONETIZATION.md). بازی فقط این‌جا را می‌شناسد؛ فروشگاه واقعی (کافه‌بازار، مایکت، Google Play، ...)
## بعداً فقط یک «درگاه» (Callable) است که با شناسهٔ محصول صدا زده می‌شود و true/false برمی‌گرداند. تا وقتی
## Entitlements.PAYMENTS_ENABLED خاموش است همهٔ محتوا باز است و خریدی انجام نمی‌شود.
## هر محصول یک «حق استفاده» (entitlement) است، نه اثر بازی: kind = pack (بستهٔ طرح) | style (بستهٔ ظاهر) | world (جهان ویژه) | flag.

const Entitlements = preload("res://scripts/client/entitlements.gd")
const Scenarios = preload("res://scripts/shared/scenarios.gd")
const Packs = preload("res://scripts/shared/blueprint_packs.gd")
const Cosmetics = preload("res://scripts/shared/cosmetics.gd")

const AD_FREE := "ads_free"


## همهٔ محصول‌ها: {شناسهٔ محصول: {kind, ref}}؛ از بسته‌ها و جهان‌های ویژهٔ موجود ساخته می‌شود تا با افزودن محتوا خودکار به‌روز شود.
static func products() -> Dictionary:
	var out: Dictionary = {}
	for pid in Packs.ids():
		if Packs.is_premium(str(pid)):
			out["pack_" + str(pid)] = {"kind": "pack", "ref": str(pid)}
	for sid in Cosmetics.PACKS:
		out["style_" + str(sid)] = {"kind": "style", "ref": str(sid)}
	for wid in Scenarios.ids():
		if Scenarios.is_premium(str(wid)):
			out["world_" + str(wid)] = {"kind": "world", "ref": str(wid)}
	out[AD_FREE] = {"kind": "flag", "ref": AD_FREE}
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
		"world":
			Entitlements.unlock(ref)
		"flag":
			Entitlements.set_flag(ref)
	return owned(product_id)


## خرید با درگاه: gateway.call(product_id) -> bool (true = پرداخت تأیید شد). خروجی: {ok} یا {ok:false, error}.
## خطاها: bad_product | already_owned | payments_off | no_gateway | payment_failed.
static func buy(product_id: String, gateway: Callable, payments_enabled: bool = Entitlements.PAYMENTS_ENABLED) -> Dictionary:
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

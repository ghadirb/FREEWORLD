extends Node
## پل بین بازی و فروشگاه واقعی (مایکت یا بازار) از طریق پلاگین اندروید «FreeworldBilling» (docs/STORES.md).
## همهٔ منطق «چه چیزی مال کیست» در Purchases/Entitlements می‌ماند؛ این‌جا فقط پیام‌های ناهمزمان پلاگین ترجمه می‌شوند.
## فروشگاه خودش امضای خرید را با کلید عمومی برنامه بررسی می‌کند و ما فقط ادعای «خریده» را از مسیر پلاگین می‌پذیریم.

const Purchases = preload("res://scripts/client/purchases.gd")
const StoreInfo = preload("res://scripts/client/store_info.gd")

## نتیجهٔ خرید: error یکی از "" | canceled | already_owned | payment_failed | busy | no_gateway | bad_product
signal purchase_done(product_id: String, ok: bool, error: String)
## پایان هم‌گام‌سازی فهرست خریدها با فروشگاه
signal synced(granted: int, revoked: int)

var ready_ok := false
var _plugin: Object = null
var _pending := false


## تنها نمونه را زیر والد می‌سازد/برمی‌گرداند.
static func ensure(parent: Node) -> Node:
	var existing := parent.get_node_or_null("StoreBridge")
	if existing != null:
		return existing
	var n: Node = (load("res://scripts/client/store_bridge.gd") as GDScript).new()
	n.name = "StoreBridge"
	parent.add_child(n)
	return n


func _ready() -> void:
	_plugin = StoreInfo.plugin()
	if _plugin == null:
		return
	_plugin.connect("billing_ready", _on_ready_signal)
	_plugin.connect("inventory_result", _on_inventory)
	_plugin.connect("purchase_result", _on_purchase)
	# هم‌گام‌سازی خریدها در شروع برنامه الزامی است (مستندات مایکت/بازار)
	_plugin.call("start", JSON.stringify(sku_list()))


static func sku_list() -> Array:
	return Purchases.for_sale()


func buy(product_id: String) -> Dictionary:
	if _plugin == null:
		return {"ok": false, "error": "no_gateway"}
	if not Purchases.has(product_id) or Purchases.NOT_FOR_SALE_YET.has(product_id):
		return {"ok": false, "error": "bad_product"}
	if Purchases.owned(product_id):
		return {"ok": false, "error": "already_owned"}
	if _pending:
		return {"ok": false, "error": "busy"}
	if not ready_ok:
		return {"ok": false, "error": "no_gateway"}
	_pending = true
	# رشتهٔ تصادفی یک‌بارمصرف؛ پلاگین بازگشت همان رشته را کنار خرید بررسی می‌کند (Developer Payload)
	var crypto := Crypto.new()
	var payload: String = crypto.generate_random_bytes(12).hex_encode()
	_plugin.call("buy", product_id, payload)
	return {"ok": true}


func refresh() -> void:
	if _plugin != null and ready_ok:
		_plugin.call("refresh")


func _on_ready_signal(ok: bool, _message: String) -> void:
	ready_ok = ok


func _on_inventory(ok: bool, owned_json: String, prices_json: String, _message: String) -> void:
	if not ok:
		return
	var owned = JSON.parse_string(owned_json)
	var prices = JSON.parse_string(prices_json)
	if prices is Dictionary:
		Purchases.store_prices = prices
	if owned is Array:
		var r: Dictionary = Purchases.sync_with_store(owned)
		synced.emit(int(r["granted"]), int(r["revoked"]))


func _on_purchase(product_id: String, ok: bool, code: String, _message: String) -> void:
	_pending = false
	if ok or code == "already_owned":
		# «قبلاً مالک بوده‌اید» یعنی فروشگاه خرید را دارد؛ حق استفاده را اعمال می‌کنیم
		Purchases.grant(product_id)
		purchase_done.emit(product_id, true, "")
		return
	match code:
		"canceled":
			purchase_done.emit(product_id, false, "canceled")
		_:
			purchase_done.emit(product_id, false, "payment_failed")

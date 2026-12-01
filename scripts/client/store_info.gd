extends RefCounted
## اطلاعات سبک دربارهٔ فروشگاه واقعی (مایکت/بازار). فقط پلاگین اندروید «FreeworldBilling» را می‌شناسد؛
## در خروجی‌های دیگر (دسکتاپ، APK عمومی، آزمون‌ها) وجود ندارد و همه‌چیز مثل قبل رایگان و باز می‌ماند.

const PLUGIN := "FreeworldBilling"


static func available() -> bool:
	return Engine.has_singleton(PLUGIN)


static func plugin() -> Object:
	return Engine.get_singleton(PLUGIN) if available() else null


## "myket" | "bazaar" | "" (بدون فروشگاه)
static func store_name() -> String:
	var p := plugin()
	return str(p.call("store_name")) if p != null else ""

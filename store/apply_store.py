#!/usr/bin/env python3
"""آماده‌سازی قالب گریدل Godot (android/build) برای یک فروشگاه: مایکت یا بازار.

استفاده:  python3 store/apply_store.py myket|bazaar
کلید عمومی برنامه از متغیر محیطی MYKET_PUBLIC_KEY یا BAZAAR_PUBLIC_KEY خوانده می‌شود (کلید عمومی محرمانه نیست
ولی در مخزن نگه داشته نمی‌شود). اگر نبود، یک مقدار PLACEHOLDER می‌گذارد تا ساخت آزمایشی ممکن باشد؛ در این حالت
پلاگین خرید را فعال نمی‌کند (no_public_key).
"""
import os
import re
import shutil
import sys

STORES = {
    "myket": {
        "app_id": "ir.mservices.market",
        "bind": "ir.mservices.market.InAppBillingService.BIND",
        "permission": "ir.mservices.market.BILLING",
        "env": "MYKET_PUBLIC_KEY",
    },
    "bazaar": {
        "app_id": "com.farsitel.bazaar",
        "bind": "ir.cafebazaar.pardakht.InAppBillingService.BIND",
        "permission": "com.farsitel.bazaar.permission.PAY_THROUGH_BAZAAR",
        "env": "BAZAAR_PUBLIC_KEY",
    },
}
LIB = "com.github.myketstore:myket-billing-client:1.6"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "android", "build")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def write(p, s):
    with open(p, "w", encoding="utf-8") as f:
        f.write(s)


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in STORES:
        sys.exit("usage: apply_store.py myket|bazaar")
    name = sys.argv[1]
    cfg = STORES[name]
    if not os.path.isfile(os.path.join(BUILD, "build.gradle")):
        sys.exit("android/build not found: install the Android build template first")
    key = os.environ.get(cfg["env"], "").strip()
    if not key:
        print("WARNING: %s is empty; using a placeholder (purchases stay disabled)" % cfg["env"])
        key = "PLACEHOLDER_KEY"
    if not re.fullmatch(r"[A-Za-z0-9+/=_-]+", key):
        sys.exit("public key has unexpected characters")

    # 1) سورس پلاگین
    dst = os.path.join(BUILD, "src", "com", "freeworld", "billing")
    os.makedirs(dst, exist_ok=True)
    shutil.copy(os.path.join(ROOT, "store", "plugin", "FreeworldBilling.java"), dst)

    # 2) build.gradle: مخزن JitPack، کتابخانه، و placeholderهای مانیفست
    g = read(os.path.join(BUILD, "build.gradle"))
    if "jitpack.io" not in g:
        g = g.replace("gradlePluginPortal()", "gradlePluginPortal()\n        maven { url 'https://jitpack.io' }", 1)
    if LIB not in g:
        g = g.replace("dependencies {\n", "dependencies {\n    implementation '%s'\n" % LIB, 1)
    ph = ('manifestPlaceholders = [godotEditorVersion: getGodotEditorVersion(),\n'
          '                marketApplicationId: "%s",\n'
          '                marketBindAddress: "%s",\n'
          '                marketPermission: "%s"]') % (cfg["app_id"], cfg["bind"], cfg["permission"])
    g = re.sub(r"manifestPlaceholders = \[[^\]]*\]", lambda m: ph, g, count=1)
    write(os.path.join(BUILD, "build.gradle"), g)

    # 3) AndroidManifest: ثبت پلاگین و تنظیمات فروشگاه
    mpath = os.path.join(BUILD, "AndroidManifest.xml")
    m = read(mpath)
    meta = (
        '        <meta-data android:name="org.godotengine.plugin.v2.FreeworldBilling" android:value="com.freeworld.billing.FreeworldBilling" />\n'
        '        <meta-data android:name="com.freeworld.store" android:value="%s" />\n'
        '        <meta-data android:name="com.freeworld.iab_key" android:value="%s" />\n'
    ) % (name, key)
    m = re.sub(r'\s*<meta-data android:name="(org\.godotengine\.plugin\.v2\.FreeworldBilling|com\.freeworld\.store|com\.freeworld\.iab_key)"[^>]*/>', "", m)
    m = m.replace("        <activity\n            android:name=\".GodotApp\"", meta + "\n        <activity\n            android:name=\".GodotApp\"", 1)
    if "com.freeworld.store" not in m:
        sys.exit("could not patch AndroidManifest.xml (template changed?)")
    write(mpath, m)

    # 4) ProGuard (در صورت فعال بودن minify)
    print("store '%s' applied (key length %d)" % (name, len(key)))


if __name__ == "__main__":
    main()

package com.freeworld.billing;

import android.app.Activity;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.util.Log;

import androidx.annotation.NonNull;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import ir.myket.billingclient.IabHelper;
import ir.myket.billingclient.util.IabResult;
import ir.myket.billingclient.util.Inventory;
import ir.myket.billingclient.util.Purchase;
import ir.myket.billingclient.util.SkuDetails;

/**
 * پلاگین پرداخت درون‌برنامه‌ای FREEWORLD برای مایکت و کافه‌بازار.
 * هر دو فروشگاه از یک پروتکل (IAB v3) استفاده می‌کنند؛ فروشگاه هر خروجی با meta-data مانیفست مشخص می‌شود
 * (com.freeworld.store و com.freeworld.iab_key) که اسکریپت store/apply_store.py هنگام ساخت می‌نویسد.
 * همهٔ محصول‌ها «مصرف‌نشدنی» هستند (فقط حق استفاده: ظاهر، بستهٔ ساخت، ...) پس هرگز Consume نمی‌شوند.
 */
public class FreeworldBilling extends GodotPlugin {
    private static final String TAG = "FreeworldBilling";

    private static final SignalInfo SIG_READY = new SignalInfo("billing_ready", Boolean.class, String.class);
    private static final SignalInfo SIG_INVENTORY = new SignalInfo("inventory_result", Boolean.class, String.class, String.class, String.class);
    private static final SignalInfo SIG_PURCHASE = new SignalInfo("purchase_result", String.class, Boolean.class, String.class, String.class);

    private IabHelper helper;
    private boolean setupOk = false;
    private List<String> skus = new ArrayList<>();
    private final Map<String, String> expectedPayload = new HashMap<>();
    private String store = "";
    private String publicKey = "";

    public FreeworldBilling(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "FreeworldBilling";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(SIG_READY);
        s.add(SIG_INVENTORY);
        s.add(SIG_PURCHASE);
        return s;
    }

    private void readConfig() {
        Activity a = getActivity();
        if (a == null) return;
        try {
            ApplicationInfo ai = a.getPackageManager().getApplicationInfo(a.getPackageName(), PackageManager.GET_META_DATA);
            Bundle md = ai.metaData;
            if (md != null) {
                store = String.valueOf(md.getString("com.freeworld.store", ""));
                publicKey = String.valueOf(md.getString("com.freeworld.iab_key", ""));
            }
        } catch (Exception e) {
            Log.e(TAG, "config", e);
        }
    }

    @UsedByGodot
    public String store_name() {
        if (store.isEmpty()) readConfig();
        return store;
    }

    /** skusJson: آرایهٔ JSON از شناسهٔ همهٔ محصول‌ها. باید در شروع برنامه صدا زده شود. */
    @UsedByGodot
    public void start(final String skusJson) {
        final Activity a = getActivity();
        if (a == null) {
            emitSignal(SIG_READY.getName(), false, "no_activity");
            return;
        }
        readConfig();
        skus = new ArrayList<>();
        try {
            JSONArray arr = new JSONArray(skusJson);
            for (int i = 0; i < arr.length(); i++) skus.add(arr.getString(i));
        } catch (JSONException e) {
            Log.e(TAG, "bad sku list", e);
        }
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                if (helper != null) return;
                if (publicKey.isEmpty() || publicKey.startsWith("PLACEHOLDER")) {
                    emitSignal(SIG_READY.getName(), false, "no_public_key");
                    return;
                }
                try {
                    helper = new IabHelper(a, publicKey);
                    helper.startSetup(new IabHelper.OnIabSetupFinishedListener() {
                        @Override
                        public void onIabSetupFinished(IabResult result) {
                            if (helper == null) return;
                            setupOk = result.isSuccess();
                            emitSignal(SIG_READY.getName(), setupOk, String.valueOf(result.getMessage()));
                            if (setupOk) queryInventory();
                        }
                    });
                } catch (Exception e) {
                    Log.e(TAG, "setup", e);
                    emitSignal(SIG_READY.getName(), false, String.valueOf(e.getMessage()));
                }
            }
        });
    }

    @UsedByGodot
    public void refresh() {
        Activity a = getActivity();
        if (a == null) return;
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                queryInventory();
            }
        });
    }

    private void queryInventory() {
        if (helper == null || !setupOk) {
            emitSignal(SIG_INVENTORY.getName(), false, "[]", "{}", "not_ready");
            return;
        }
        try {
            helper.queryInventoryAsync(true, skus, new IabHelper.QueryInventoryFinishedListener() {
                @Override
                public void onQueryInventoryFinished(IabResult result, Inventory inv) {
                    if (helper == null) return;
                    if (result.isFailure() || inv == null) {
                        emitSignal(SIG_INVENTORY.getName(), false, "[]", "{}", String.valueOf(result.getMessage()));
                        return;
                    }
                    JSONArray owned = new JSONArray();
                    JSONObject prices = new JSONObject();
                    for (String sku : skus) {
                        Purchase p = inv.getPurchase(sku);
                        if (p != null && p.getPurchaseState() == 0) owned.put(sku);
                        SkuDetails d = inv.getSkuDetails(sku);
                        if (d != null) {
                            try {
                                prices.put(sku, d.getPrice());
                            } catch (JSONException ignored) {
                            }
                        }
                    }
                    emitSignal(SIG_INVENTORY.getName(), true, owned.toString(), prices.toString(), "");
                }
            });
        } catch (Exception e) {
            Log.e(TAG, "inventory", e);
            emitSignal(SIG_INVENTORY.getName(), false, "[]", "{}", String.valueOf(e.getMessage()));
        }
    }

    /** خرید یک محصول؛ payload رشتهٔ تصادفی یک‌بارمصرف است که فروشگاه کنار خرید برمی‌گرداند. */
    @UsedByGodot
    public void buy(final String sku, final String payload) {
        final Activity a = getActivity();
        if (a == null) {
            emitSignal(SIG_PURCHASE.getName(), sku, false, "failed", "no_activity");
            return;
        }
        a.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                if (helper == null || !setupOk) {
                    emitSignal(SIG_PURCHASE.getName(), sku, false, "failed", "not_ready");
                    return;
                }
                expectedPayload.put(sku, payload);
                try {
                    helper.launchPurchaseFlow(a, sku, new IabHelper.OnIabPurchaseFinishedListener() {
                        @Override
                        public void onIabPurchaseFinished(IabResult result, Purchase p) {
                            if (helper == null) return;
                            String exp = expectedPayload.remove(sku);
                            if (result.isFailure() || p == null) {
                                int r = result.getResponse();
                                String code = "failed";
                                if (r == IabHelper.BILLING_RESPONSE_RESULT_USER_CANCELED || r == IabHelper.IABHELPER_USER_CANCELLED) {
                                    code = "canceled";
                                } else if (r == IabHelper.BILLING_RESPONSE_RESULT_ITEM_ALREADY_OWNED) {
                                    code = "already_owned";
                                }
                                emitSignal(SIG_PURCHASE.getName(), sku, false, code, String.valueOf(result.getMessage()));
                                return;
                            }
                            // امضای خرید را خود کتابخانه با کلید عمومی بررسی کرده؛ این‌جا شناسهٔ محصول و payload را هم می‌سنجیم
                            String got = p.getDeveloperPayload();
                            boolean payloadBad = exp != null && got != null && !got.isEmpty() && !got.equals(exp);
                            if (!sku.equals(p.getSku()) || p.getPurchaseState() != 0 || payloadBad) {
                                emitSignal(SIG_PURCHASE.getName(), sku, false, "failed", "verification");
                                return;
                            }
                            emitSignal(SIG_PURCHASE.getName(), sku, true, "", "");
                        }
                    }, payload);
                } catch (Exception e) {
                    Log.e(TAG, "purchase", e);
                    emitSignal(SIG_PURCHASE.getName(), sku, false, "failed", String.valueOf(e.getMessage()));
                }
            }
        });
    }

    @Override
    public void onMainDestroy() {
        super.onMainDestroy();
        if (helper != null) {
            try {
                helper.dispose();
            } catch (Exception ignored) {
            }
            helper = null;
        }
    }
}

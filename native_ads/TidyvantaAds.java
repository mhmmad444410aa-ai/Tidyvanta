package com.mhmmad.tidyvanta.ads;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.SharedPreferences;
import android.os.SystemClock;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import com.huawei.hms.ads.AdListener;
import com.huawei.hms.ads.AdParam;
import com.huawei.hms.ads.BannerAdSize;
import com.huawei.hms.ads.HwAds;
import com.huawei.hms.ads.InterstitialAd;
import com.huawei.hms.ads.NonPersonalizedAd;
import com.huawei.hms.ads.RequestOptions;
import com.huawei.hms.ads.banner.BannerView;
import com.huawei.hms.ads.consent.inter.Consent;
import com.huawei.hms.ads.consent.inter.ConsentUpdateListener;
import com.huawei.hms.ads.consent.constant.ConsentStatus;
import com.huawei.hms.ads.consent.bean.AdProvider;
import java.util.List;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.Collections;
import java.util.Set;

public final class TidyvantaAds extends GodotPlugin {
    private static final String TAG = "TidyvantaAds";
    private static final String BANNER = "g7q84pmqjd";
    private static final String INTERSTITIAL = "b7q8wktp6q";
    private static final long MIN_INTERVAL = 120000L;
    private static final int MIN_STAGES = 3;
    private BannerView banner;
    private FrameLayout strip;
    private InterstitialAd interstitial;
    private AlertDialog consentDialog;
    private volatile boolean allowed = false;
    private volatile boolean privacyRequired = false;
    private boolean consentCheckStarted;
    private List<AdProvider> providers = Collections.emptyList();
    private boolean initialized, destroyed, resumed = true, wantsBanner, waitingNext;
    private int stages;
    private long lastShown = SystemClock.elapsedRealtime();
    private long lastLoad = -30000L;
    private String language = "en";
    public TidyvantaAds(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "TidyvantaAds"; }
    @Override public Set<SignalInfo> getPluginSignals() {
        return Collections.singleton(new SignalInfo("next_ready"));
    }
    private void ui(Runnable work) {
        Activity a = getActivity();
        if (a != null) a.runOnUiThread(() -> {
            if (destroyed || a.isFinishing()) return;
            try { work.run(); } catch (Exception | LinkageError e) {
                Log.w(TAG, "Ad operation unavailable", e);
                if (waitingNext) finishNext();
            }
        });
    }
    private SharedPreferences prefs() {
        return getActivity().getSharedPreferences("tidyvanta_ad_privacy_v1", 0);
    }
    private boolean qa() { return getActivity().getPackageName().endsWith(".qa"); }
    private int dp(int n) { return Math.round(n * getActivity().getResources().getDisplayMetrics().density); }
    private String tr(String en, String ar, String pt, String ru, String tur) {
        switch (language) { case "ar": return ar; case "pt_BR": return pt; case "ru": return ru; case "tr": return tur; default: return en; }
    }
    @UsedByGodot public void start(String locale) {
        ui(() -> {
            language = locale;
            if (consentCheckStarted) return;
            consentCheckStarted = true;
            Log.i(TAG, "Bridge ready; test mode=" + qa());
            if (qa()) { allowed = true; initialize(); return; }
            Consent.getInstance(getActivity().getApplicationContext()).requestConsentUpdate(new ConsentUpdateListener() {
                @Override public void onSuccess(ConsentStatus status, boolean needed, List<AdProvider> adProviders) {
                    ui(() -> {
                        privacyRequired = needed;
                        providers = adProviders == null ? Collections.emptyList() : adProviders;
                        if (prefs().contains("adult_consent") && !prefs().getBoolean("adult_consent", false)) {
                            allowed = false; // Respect explicit previous refusal.
                        } else if (!needed || status == ConsentStatus.PERSONALIZED || status == ConsentStatus.NON_PERSONALIZED) {
                            allowed = true; initialize();
                        } else openChoice();
                    });
                }
                @Override public void onFail(String errorDescription) {
                    // No unverified consent: game stays playable; retry next launch.
                    Log.w(TAG, "Consent region check unavailable; advertising deferred");
                }
            });
        });
    }
    @UsedByGodot public boolean privacyRequired() { return privacyRequired; }
    @UsedByGodot public void privacy(String locale) { ui(() -> { language = locale; if (privacyRequired) openChoice(); }); }
    private void openChoice() {
        if (!privacyRequired || (consentDialog != null && consentDialog.isShowing())) return;
        Activity a = getActivity();
        consentDialog = new AlertDialog.Builder(a)
            .setTitle(tr("Privacy consent","موافقة الخصوصية","Consentimento de privacidade","Согласие на обработку данных","Gizlilik onayı"))
            .setMessage(tr(
                "Petal Ads may process device identifiers, network and ad interaction information to deliver non-personalised ads. Only adults who agree may permit this. If you are under 18 or do not agree, decline data processing. You can change consent in Settings.",
                "قد تعالج Petal Ads معرّفات الجهاز ومعلومات الشبكة والتفاعل مع الإعلان لعرض إعلانات غير مخصصة. لا تسمح بذلك إلا إذا كنت بالغًا وموافقًا. إذا كنت دون 18 عامًا أو لا توافق، ارفض معالجة البيانات. يمكنك تغيير الموافقة من الإعدادات.",
                "A Petal Ads pode tratar identificadores do dispositivo, rede e interações para anúncios não personalizados. Permita apenas se você for adulto e concordar. Menores de 18 anos ou quem não concordar devem recusar o tratamento de dados. Altere o consentimento nas configurações.",
                "Petal Ads может обрабатывать идентификаторы устройства, данные сети и взаимодействий для неперсонализированной рекламы. Разрешайте только если вы совершеннолетний и согласны. До 18 лет или при несогласии откажитесь от обработки данных. Согласие можно изменить в настройках.",
                "Petal Ads kişiselleştirilmemiş reklamlar için cihaz tanımlayıcılarını, ağ ve etkileşim verilerini işleyebilir. Yalnızca yetişkinseniz ve kabul ediyorsanız izin verin. 18 yaş altındaysanız veya kabul etmiyorsanız veri işlemeyi reddedin. Onayı ayarlardan değiştirebilirsiniz."))
            .setPositiveButton(tr("Adult, I agree","أنا بالغ وأوافق","Sou adulto e aceito","Мне 18+, согласен","Yetişkinim, kabul"), (d,w) -> setConsent(true))
            .setNegativeButton(tr("Decline","رفض","Recusar","Отклонить","Reddet"), (d,w) -> setConsent(false))
            .setOnCancelListener(d -> setConsent(false)).create();
        consentDialog.show();
    }
    private void setConsent(boolean yes) {
        prefs().edit().putBoolean("adult_consent", yes).apply();
        allowed = yes;
        if (yes) {
            Consent.getInstance(getActivity().getApplicationContext()).setConsentStatus(ConsentStatus.NON_PERSONALIZED);
            initialize();
        }
        else {
            Consent.getInstance(getActivity().getApplicationContext()).setConsentStatus(ConsentStatus.UNKNOWN);
            wantsBanner = false; removeBanner(); interstitial = null;
        }
    }
    private void initialize() {
        if (!allowed) return;
        if (!initialized) {
            HwAds.setRequestOptions(new RequestOptions.Builder()
                .setNonPersonalizedAd(NonPersonalizedAd.ALLOW_NON_PERSONALIZED)
                .setTagForChildProtection(1)
                .setTagForUnderAgeOfPromise(1)
                .setRequestLocation(false).build());
            HwAds.init(getActivity().getApplicationContext());
            initialized = true;
            Log.i(TAG, "Petal Ads initialized with non-personalised request options");
        }
        preload();
        if (wantsBanner) createBanner();
    }
    @UsedByGodot public int bannerHeightPx() {
        Activity a = getActivity();
        if (!allowed || a == null || a.getResources().getDisplayMetrics().widthPixels < dp(320)) return 0;
        return dp(72);
    }
    @UsedByGodot public void showBanner(boolean show) {
        ui(() -> {
            wantsBanner = show;
            if (!show) removeBanner();
            else createBanner();
        });
    }
    private void createBanner() {
        if (!allowed || !initialized || !resumed || !wantsBanner || banner != null || bannerHeightPx()==0) return;
        Activity a = getActivity();
        FrameLayout root = a.findViewById(android.R.id.content);
        if (root == null) return;
        strip = new FrameLayout(a);
        strip.setVisibility(View.INVISIBLE);
        FrameLayout.LayoutParams outer = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,dp(50),Gravity.BOTTOM);
        outer.bottomMargin = dp(8);
        root.addView(strip,outer);
        banner = new BannerView(a);
        final BannerView current = banner;
        current.setAdId(qa() ? "testw6vs28auh3" : BANNER);
        current.setBannerAdSize(BannerAdSize.BANNER_SIZE_320_50);
        current.setBannerRefresh(60);
        current.setAdListener(new AdListener() {
            @Override public void onAdLoaded() { ui(() -> { if (banner==current && wantsBanner && allowed && resumed) strip.setVisibility(View.VISIBLE); }); }
            @Override public void onAdFailed(int errorCode) { ui(() -> { if (banner==current) removeBanner(); }); }
        });
        strip.addView(current,new FrameLayout.LayoutParams(dp(320),dp(50),Gravity.CENTER));
        current.loadAd(new AdParam.Builder().build());
    }
    private void removeBanner() {
        BannerView old = banner;
        FrameLayout oldStrip = strip;
        banner = null; strip = null;
        if (oldStrip != null && oldStrip.getParent() instanceof ViewGroup)
            ((ViewGroup)oldStrip.getParent()).removeView(oldStrip);
        if (old != null) { try { old.destroy(); } catch (Exception | LinkageError e) { Log.w(TAG,"Banner cleanup",e); } }
    }
    @UsedByGodot public void stageCompleted() { ui(() -> { if (allowed) { stages++; preload(); } }); }
    private void preload() {
        if (!allowed || !initialized || !resumed || waitingNext || interstitial != null) return;
        long now = SystemClock.elapsedRealtime();
        if (now-lastLoad < 30000) return;
        lastLoad = now;
        final InterstitialAd ad = new InterstitialAd(getActivity());
        ad.setAdId(qa() ? "testb4znbuh3n2" : INTERSTITIAL);
        ad.setAdListener(new AdListener() {
            @Override public void onAdClosed() { ui(() -> { if (waitingNext) { finishNext(); } preload(); }); }
            @Override public void onAdFailed(int errorCode) { ui(() -> { if (interstitial==ad) interstitial=null; if (waitingNext) finishNext(); }); }
        });
        interstitial = ad;
        ad.loadAd(new AdParam.Builder().build());
    }
    @UsedByGodot public void requestNext() {
        ui(() -> {
            if (waitingNext) return;
            waitingNext = true;
            wantsBanner = false;
            removeBanner();
            long now = SystemClock.elapsedRealtime();
            if (!allowed || !initialized || !resumed || stages<MIN_STAGES ||
                now-lastShown<MIN_INTERVAL || interstitial==null || !interstitial.isLoaded()) {
                finishNext(); preload(); return;
            }
            InterstitialAd ready = interstitial;
            interstitial = null; stages = 0; lastShown = now;
            ready.show(getActivity());
        });
    }
    private void finishNext() { if (waitingNext) { waitingNext=false; emitSignal("next_ready"); } }
    @Override public void onMainPause() { ui(() -> { resumed=false; removeBanner(); }); }
    @Override public void onMainResume() { ui(() -> { resumed=true; if (wantsBanner) createBanner(); preload(); }); }
    @Override public void onMainDestroy() {
        destroyed=true;
        removeBanner();
        interstitial=null;
        if (consentDialog!=null) consentDialog.dismiss();
    }
}

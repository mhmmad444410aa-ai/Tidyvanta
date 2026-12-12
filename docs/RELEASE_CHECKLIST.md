# Tidyvanta: Organize 3D — 1.0.0 release preparation

Approved gameplay baseline: 7d5ed3f43d3431ae761bf6fdaa96a92a07faae0b (successful QA run 48886180122).
Portrait offline spatial organization puzzle with 12 stages, drawers, refrigerator and wardrobe, real 3D objects, progressive unlocks, star ratings, daily challenge, solver hints, expert mode, and ten settings in Arabic, English, Brazilian Portuguese, Russian and Turkish. Sound effects only.

Production application ID: com.mhmmad.tidyvanta. QA ID: com.mhmmad.tidyvanta.qa. Production version 1.0.0 / 10. Minimum SDK and target SDK must be confirmed on the final APK (approved QA reported 24 / 36).

## Release gates
- QA tests and Android 15 emulator launch passed for the approved baseline; not a physical-device pass.
- Production key must be owner-controlled and backed up offline. Never commit it, its password or its base64 encoding to Git. Never use the QA key for a store release.
- In Settings > Secrets and variables > Actions, add ANDROID_KEYSTORE_BASE64, ANDROID_KEY_ALIAS, ANDROID_KEYSTORE_PASSWORD, ANDROID_RELEASE_CERT_SHA256. If the production package was already distributed, use its original key and increase versionCode beyond the published version.
- Run the Android workflow manually with production_release enabled. It checks the non-debuggable package, certificate SHA-256, manifest, and version. The production artifact is a candidate, not proof of device compatibility.
- Install and test the exact signed ARM APK on a physical phone before submission. Test 12 stages, five languages, settings, resume, vibration, low memory and offline operation.
- Current baseline contains no integrated ad SDK. If advertising is wanted, integrate it in a separate build, verify placements and consent, revise privacy declarations, and re-run all tests. Do not claim monetization is configured.
- Store kit generated from actual UI screenshots; promo is a silent screenshot montage, not captured gameplay video. Check current console-specific assets and regional rights before upload.
- Privacy statement is external only: publish docs/privacy.html to a publicly accessible HTTPS host, verify anonymously, and review the contact route. Do not represent an unpublished URL as live.
- No automatic store submission. Confirm store region, legal requirements, content rating and signing identity before release.

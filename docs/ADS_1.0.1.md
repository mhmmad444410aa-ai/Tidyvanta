# 1.0.2 advertising and package optimization
- Automatic non-personalised requests where Huawei consent check permits, no general enable/disable ads prompt or setting. Required regional privacy consent is distinct and previous refusals are respected. Fail closed on unavailable region check. QA uses Huawei test placements, without consent dialog.
- Keep original placements, banner and interstitial timing. Treat requests conservatively as child-directed; validate audience configuration, provider disclosures and regional privacy compliance before public distribution.
- Mobile assets: 2K diffuse / 1K normal and roughness. Exclude QA/store output from export. ARM64 and ARMv7 production, x86_64 emulator-only QA. APK size audit, target 300–350 MB and hard 350 MB upper limit on release; verify actual size and visual quality before distribution.
- Original signing identity, package, existing game data and levels preserved.

# Physical Android acceptance test (not completed by CI)

Use a real Android/Huawei phone with USB debugging enabled and Android platform-tools (adb).
Install the verified test APK from the corresponding successful GitHub run. From QA version 0.5.2 onward it uses com.mhmmad.tidyvanta.qa, a separate test application that does not replace older installations or the production app. Its debug signing key is cached separately; a lost cache can still require reinstalling QA only. It is not a store release. If a previous debug build has another signing certificate, back up any progress before uninstalling it; do not uninstall automatically.

1. Connect the phone and run `adb devices -l`. Authorize the computer on the phone. Record device model, Android version, and whether the device is physical; an emulator does not qualify.
2. Start the app, enter level 1, drag every piece, rotate and return a piece, cancel outside the board, and try an occupied cell. Complete the stage and verify that only the next stage unlocks.
3. Test fridge and wardrobe after legitimate progression. Repeat at least 20 drags, including rapid drags, an interrupted gesture, and a pause/resume.
4. Record a short screen capture and collect logs immediately after testing:
   ```sh
   adb shell getprop ro.product.model
   adb shell getprop ro.build.version.release
   adb shell getprop ro.kernel.qemu
   adb shell dumpsys meminfo com.mhmmad.tidyvanta.qa > tidyvanta-memory.txt
   adb shell dumpsys gfxinfo com.mhmmad.tidyvanta.qa > tidyvanta-gfxinfo.txt
   adb logcat -d -t 3000 > tidyvanta-logcat.txt
   ```
   Godot uses a native rendering surface, so gfxinfo may not represent actual game frame pacing; do not treat it as proof of game FPS. Review logs for crashes, rendering errors, and Android ANRs. Remove unrelated personal information before sharing logs.
5. Report drag responsiveness, visual defects, heat, stutter, and device model. No physical-phone pass is claimed until this evidence is received.

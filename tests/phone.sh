set -eu
adb install -r SlingRush.apk
adb shell wm size 720x1280
adb shell wm density 280
adb logcat -c
adb shell monkey -p com.radokopacha.slingrush -c android.intent.category.LAUNCHER 1
sleep 14
adb exec-out screencap -p > home.png
adb shell input tap 1000 600
sleep 2
adb shell input swipe 630 370 630 520 2300
sleep 0.6
adb exec-out screencap -p > road.png
adb shell input tap 105 60
sleep 1
adb exec-out screencap -p > paused.png
adb logcat -d > phone.log
adb shell pidof com.radokopacha.slingrush
grep SR_AIM phone.log
grep SR_DRIVE phone.log
grep SR_PAUSE phone.log
! grep -E 'SCRIPT ERROR|FATAL EXCEPTION|Fatal signal' phone.log


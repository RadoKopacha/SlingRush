set -eu
trap 'adb logcat -d > phone.log; grep -E "SR_|SCRIPT ERROR|FATAL EXCEPTION|Fatal signal| E godot" phone.log | tail -40 || true' EXIT
wait_for() {
  for i in $(seq 1 32); do
    if adb logcat -d -s godot:I | grep -q "$1"; then return 0; fi
    sleep 1
  done
  echo "Missing $1"
  return 1
}
package=$(sed -n 's/^package\/unique_name="\(.*\)"$/\1/p' Rush/export_presets.cfg)
test -n "$package"
adb install -r SlingRush.apk
adb shell wm size 720x1280
adb shell wm density 280
adb logcat -c
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1
sleep 22
adb exec-out screencap -p > home.png
adb shell input tap 980 56
sleep 2
adb exec-out screencap -p > missions.png
adb shell input tap 1080 90
sleep 2
adb shell input tap 600 56
sleep 2
adb exec-out screencap -p > wallet.png
adb shell input tap 1080 90
sleep 2
adb shell input tap 1160 60
sleep 2
adb shell input tap 640 245
sleep 2
adb shell input tap 480 562
sleep 2
adb shell input tap 1000 600
wait_for SR_AIM
sleep 3
adb shell input touchscreen swipe 620 340 620 340 2600
wait_for SR_DRIVE
adb shell input touchscreen swipe 1100 585 1100 585 400
adb shell input touchscreen swipe 184 433 70 550 530
adb shell input tap 105 60
wait_for SR_PAUSE
adb exec-out screencap -p > paused.png
adb shell input tap 650 300
sleep 1
adb exec-out screencap -p > road.png
adb shell pidof "$package"
wait_for 'SR_INPUT boost'
wait_for 'SR_WHEEL_TURN'
if adb logcat -d | grep -E 'SCRIPT ERROR|FATAL EXCEPTION|Fatal signal'; then exit 1; fi


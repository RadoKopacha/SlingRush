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
adb install -r SlingRush.apk
adb shell wm size 720x1280
adb shell wm density 280
adb logcat -c
adb shell monkey -p com.radokopacha.slingrush.roadline -c android.intent.category.LAUNCHER 1
sleep 22
adb exec-out screencap -p > home.png
adb shell input tap 1000 600
wait_for SR_AIM
sleep 3
adb shell input touchscreen swipe 620 340 620 340 2600
wait_for SR_DRIVE
adb shell input touchscreen swipe 1100 585 1100 585 400
adb shell input touchscreen swipe 105 585 105 585 300
adb shell input tap 105 60
wait_for SR_PAUSE
adb exec-out screencap -p > paused.png
adb shell input tap 650 300
sleep 1
adb exec-out screencap -p > road.png
adb shell pidof com.radokopacha.slingrush.roadline
wait_for 'SR_INPUT boost'
wait_for 'SR_INPUT left'
if adb logcat -d | grep -E 'SCRIPT ERROR|FATAL EXCEPTION|Fatal signal'; then exit 1; fi

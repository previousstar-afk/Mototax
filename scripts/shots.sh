#!/bin/bash
set -x
OUT=media
mkdir -p $OUT
adb wait-for-device
adb shell 'while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done'
adb shell settings put global hide_error_dialogs 1
adb shell pm enable com.google.android.apps.nexuslauncher || true
adb shell settings put global window_animation_scale 1
adb shell settings put global transition_animation_scale 1
adb shell settings put global animator_duration_scale 1
adb shell svc power stayon true
sleep 45
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS || true
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command enter
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 1430
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 82 -e plugged false
adb shell am broadcast -a com.android.systemui.demo -e command network -e mobile show -e level 4 -e datatype 4g -e wifi hide
adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false
adb shell wm size
adb shell wm density
start() { adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1; adb shell am force-stop com.mototax.app; sleep 1; adb shell am start -W -n com.mototax.app/.MainActivity "$@"; }
shot() { if [ -n "$2" ]; then start --ez demo true --ei tab $1 --es sheet "$2"; else start --ez demo true --ei tab $1; fi; sleep 7; adb exec-out screencap -p > $OUT/$3.png; }
shot 0 "" 1_bugun
start --ez demo true --ei tab 1 --ez month true; sleep 7; adb exec-out screencap -p > $OUT/2_rapor.png
shot 2 "" 3_motor
shot 3 "" 4_ayarlar
shot 0 bahsis 5_bahsis
# scroll today screen
start --ez demo true --ei tab 0; sleep 7
adb shell input swipe 540 1800 540 700 600; sleep 2
adb exec-out screencap -p > $OUT/6_bugun_alt.png
# splash
start --ez demo true; sleep 0.6; adb exec-out screencap -p > $OUT/0_acilis.png
ls -la $OUT
exit 0

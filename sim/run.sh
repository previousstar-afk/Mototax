#!/bin/bash
# 5 ayrı uygulama, her birinin kendi mikrofonu, hoparlörü ve ayarları var.
N=5; export PHONES=$N SIMDIR=/tmp/sim; rm -rf $SIMDIR; mkdir -p $SIMDIR
APP=$(ls build/linux/x64/release/bundle/motocall)
espeak-ng -v tr -s 150 -w $SIMDIR/k.wav "Merhaba arkadaşlar, ben konvoydan konuşuyorum. Üç yüz metre sonra sağa dönüyoruz. Herkes beni duyuyor mu?"
for i in $(seq 0 $((N-1))); do
  H=$SIMDIR/h$i; mkdir -p $H/run $H/data $H/conf; chmod 700 $H/run
  export HOME=$H XDG_RUNTIME_DIR=$H/run XDG_DATA_HOME=$H/data XDG_CONFIG_HOME=$H/conf
  pulseaudio -n --daemonize=yes --exit-idle-time=-1 --log-target=file:$H/pulse.txt \
    -L "module-native-protocol-unix socket=$H/run/p.sock auth-anonymous=1" \
    -L "module-null-sink sink_name=out" -L "module-null-sink sink_name=konus" \
    -L "module-remap-source master=konus.monitor source_name=mikrofon"
  export PULSE_SERVER=unix:$H/run/p.sock
  sleep 1; pactl set-default-sink out; pactl set-default-source mikrofon
  (while true; do paplay -d konus $SIMDIR/k.wav || sleep 1; done) >/dev/null 2>&1 &
  LOOPS="$LOOPS $!"
  PHONE=$i dbus-run-session xvfb-run -a "$APP" > $SIMDIR/log$i.txt 2>&1 &
done
for t in $(seq 1 90); do sleep 4; [ $(ls $SIMDIR/sonuc*.json 2>/dev/null | wc -l) = $N ] && break; done
cat $SIMDIR/sonuc*.json; for i in $(seq 0 $((N-1))); do echo "--- log $i"; tail -25 $SIMDIR/log$i.txt; done
kill $LOOPS; pkill paplay; pkill motocall; pkill Xvfb; pkill pulseaudio; exit 0

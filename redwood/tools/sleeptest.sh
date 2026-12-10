#!/system/bin/sh
# Suvkernel screen-off sleep test. Runs on the phone as root, needs no adb while it runs.
#
#   su -c "nohup sh /data/local/tmp/sleeptest.sh [seconds] >/dev/null 2>&1 &"
#
# Waits for the screen to go off, lets it settle, then measures for [seconds] (default 600):
# suspend rounds and aborts, what woke the phone, how long the SoC really slept (CXSD/AOSD/DDR
# from qcom_stats), and battery drain. Result: /sdcard/Download/sleeptest-<date>.txt

DUR=${1:-600}
SETTLE=60          # Doze needs a moment after screen-off before it settles
WAIT_MAX=1800      # give up if the screen does not go off within 30 min
TICKS_PER_S=19200000   # qcom_stats counts in 19.2 MHz ticks

OUT=/sdcard/Download/sleeptest-$(date +%Y%m%d-%H%M).txt
TMP=/data/local/tmp/sleeptest.$$
mkdir -p $TMP
[ -d /sys/kernel/debug/qcom_stats ] || mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
Q=/sys/kernel/debug/qcom_stats

screen() { dumpsys power 2>/dev/null | grep -m1 -oE 'mWakefulness=[A-Za-z]+' | cut -d= -f2; }
acc() { grep -m1 Accumulated $Q/$1 2>/dev/null | awk '{print $3}'; }
up() { cut -d' ' -f1 /proc/uptime; }
uah() { cat /sys/class/power_supply/battery/charge_counter; }

log() { echo "$*" >> $OUT; }
: > $OUT
log "Suvkernel sleep test, started $(date '+%F %T')"
log "kernel $(uname -r) $(uname -v | cut -d' ' -f1)"
log "idle governor $(cat /sys/devices/system/cpu/cpuidle/current_governor), schedstats $(cat /proc/sys/kernel/sched_schedstats), mobile_data_always_on $(settings get global mobile_data_always_on), quick tap $(settings get secure columbus_enabled)"
log "battery $(cat /sys/class/power_supply/battery/status), usb online $(cat /sys/class/power_supply/usb/online)"

# 1. Wait for screen off
n=0
while [ "$(screen)" = Awake ] && [ $n -lt $WAIT_MAX ]; do sleep 5; n=$((n + 5)); done
if [ "$(screen)" = Awake ]; then log "Screen stayed on for $WAIT_MAX s, test not run."; rm -rf $TMP; exit 1; fi
log "screen off after ${n}s, settling ${SETTLE}s"
sleep $SETTLE

# 2. Measure
t0=$(up); b0=$(uah); ok0=$(cat /sys/power/suspend_stats/success); f0=$(cat /sys/power/suspend_stats/fail)
c0=$(acc cxsd); a0=$(acc aosd); d0=$(acc ddr)
dmesg > $TMP/dmesg0
okp=$ok0; fp=$f0; awake=0; end=$(( $(date +%s) + DUR ))
while [ $(date +%s) -lt $end ]; do
  ok=$(cat /sys/power/suspend_stats/success); f=$(cat /sys/power/suspend_stats/fail)
  if [ "$ok" != "$okp" ] || [ "$f" != "$fp" ]; then
    # one line per round; the file can hold several reasons, and an abort has no trailing newline
    echo "$(cat /sys/kernel/wakeup_reasons/last_resume_reason 2>/dev/null | tr '\n' ' ')" >> $TMP/reasons
    okp=$ok; fp=$f
  fi
  [ "$(screen)" = Awake ] && awake=$((awake + 1))
  sleep 1
done
t1=$(up); b1=$(uah); ok1=$(cat /sys/power/suspend_stats/success); f1=$(cat /sys/power/suspend_stats/fail)
c1=$(acc cxsd); a1=$(acc aosd); d1=$(acc ddr)
dmesg > $TMP/dmesg1

# 3. Summary
el=$(echo "$t0 $t1" | awk '{printf "%.0f", $2 - $1}')
pct() { echo "$1 $2 $el $TICKS_PER_S" | awk '{printf "%.0f s (%.0f%%)", ($2-$1)/$4, 100*($2-$1)/$4/$3}'; }
log ""
log "== Result over ${el}s, screen on for ~${awake}s of it"
log "suspend: $((ok1 - ok0)) ok, $((f1 - f0)) aborted"
log "SoC deep sleep (CXSD): $(pct $c0 $c1)"
log "AOSS sleep (AOSD):     $(pct $a0 $a1)"
log "DDR low power:         $(pct $d0 $d1)"
echo "$b0 $b1 $el" | awk '{d=($1-$2)/1000; printf "battery: %.0f mAh used, average %.1f mA\n", d, d*3600/$3}' >> $OUT
log ""
log "== What woke it or stopped suspend (count)"
[ -f $TMP/reasons ] && sed -E 's/^Abort: //; s/^[0-9]+ //' $TMP/reasons | sort | uniq -c | sort -rn | head -15 >> $OUT
log ""
log "== Abort lines from the kernel log during the test (count)"
diff $TMP/dmesg0 $TMP/dmesg1 2>/dev/null | grep -E '^>' | grep -E 'Abort|failed to suspend|Pending Wakeup' |
  sed -E 's/^> *\[ *[0-9.]+\] //' | sort | uniq -c | sort -rn | head -10 >> $OUT
log ""
log "finished $(date '+%F %T')"
rm -rf $TMP

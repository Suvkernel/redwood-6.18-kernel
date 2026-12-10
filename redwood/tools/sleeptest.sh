#!/system/bin/sh
# Suvkernel screen-off sleep test. Runs on the phone as root, needs no adb while it runs.
#
#   su -c "nohup sh /data/local/tmp/sleeptest.sh [seconds] [teo setting ...] >/dev/null 2>&1 &"
#
# A teo setting is name=value for a file in /sys/module/teo/parameters (screen_off_tick=0), or
# a bare number for deep_bias. With several given, runs one measurement per setting, back to
# back, each in its own result file, so they can be compared in one screen-off session.
#
# Waits for the screen to go off, lets it settle, then measures for [seconds] (default 600):
# suspend rounds and aborts, what woke the phone, how long the SoC really slept (CXSD/AOSD/DDR
# from qcom_stats), and battery drain. Result: /sdcard/Download/sleeptest-<date>.txt

DUR=${1:-600}
[ $# -gt 0 ] && shift
TEO=/sys/module/teo/parameters
if [ $# -gt 1 ]; then
  # one run per value; the screen is already off after the first, so each run starts at once
  for b in "$@"; do sh "$0" "$DUR" "$b"; done
  exit 0
fi
case "$1" in
  *=*) [ -w "$TEO/${1%%=*}" ] && echo "${1#*=}" > "$TEO/${1%%=*}" ;;
  ?*)  [ -w $TEO/deep_bias ] && echo "$1" > $TEO/deep_bias ;;
esac
SETTLE=60          # Doze needs a moment after screen-off before it settles
WAIT_MAX=1800      # give up if the screen does not go off within 30 min
TICKS_PER_S=19200000   # qcom_stats counts in 19.2 MHz ticks

OUT=/sdcard/Download/sleeptest-$(date +%Y%m%d-%H%M%S).txt
TMP=/data/local/tmp/sleeptest.$$
mkdir -p $TMP
[ -d /sys/kernel/debug/qcom_stats ] || mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
Q=/sys/kernel/debug/qcom_stats

screen() { dumpsys power 2>/dev/null | grep -m1 -oE 'mWakefulness=[A-Za-z]+' | cut -d= -f2; }
acc() { grep -m1 Accumulated $Q/$1 2>/dev/null | awk '{print $3}'; }
up() { cut -d' ' -f1 /proc/uptime; }
uah() { cat /sys/class/power_supply/battery/charge_counter; }
# Kernel wakeup sources: name, times it woke the system, times activated, ms held
wsrc() { for w in /sys/class/wakeup/wakeup*; do
  echo "$(cat $w/name 2>/dev/null | tr ' ' _) $(cat $w/wakeup_count 2>/dev/null) $(cat $w/active_count 2>/dev/null) $(cat $w/total_time_ms 2>/dev/null)"; done; }
# Interrupts summed over all CPUs: irq, count, name
irqs() { awk 'NR>1{s=0; for(i=2;i<=9;i++) s+=$i; n=""; for(i=10;i<=NF;i++) n=n" "$i; print $1, s, n}' /proc/interrupts; }
# cpuidle per CPU and state: cpu state name usage time_us above below
idle() { for c in /sys/devices/system/cpu/cpu[0-9]*; do for s in $c/cpuidle/state*; do
  echo "${c##*cpu} ${s##*state} $(cat $s/name) $(cat $s/usage) $(cat $s/time) $(cat $s/above) $(cat $s/below)"; done; done; }

log() { echo "$*" >> $OUT; }
: > $OUT
log "Suvkernel sleep test, started $(date '+%F %T')"
log "kernel $(uname -r) $(uname -v | cut -d' ' -f1)"
log "idle governor $(cat /sys/devices/system/cpu/cpuidle/current_governor) ($(cd $TEO 2>/dev/null && grep . * | tr '\n' ' ')), schedstats $(cat /proc/sys/kernel/sched_schedstats), mobile_data_always_on $(settings get global mobile_data_always_on), quick tap $(settings get secure columbus_enabled)"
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
wsrc > $TMP/w0; irqs > $TMP/i0; idle > $TMP/c0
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
wsrc > $TMP/w1; irqs > $TMP/i1; idle > $TMP/c1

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
log "== Kernel wakeup sources (woke system, times held, ms held), top by ms held"
awk 'NR==FNR{w[$1]=$2;a[$1]=$3;t[$1]=$4;next} ($1 in a){dw=$2-w[$1];da=$3-a[$1];dt=$4-t[$1]; if(da>0||dw>0) printf "%-40s %5d %6d %8d\n",$1,dw,da,dt}' $TMP/w0 $TMP/w1 | sort -k4 -rn | head -15 >> $OUT
log ""
log "== Interrupts during the test (count, per second), top 12"
awk -v el=$el 'NR==FNR{c[$1]=$2;next} ($1 in c){d=$2-c[$1]; if(d>0){$2=""; printf "%8d %6.1f/s %s\n", d, d/el, $0}}' $TMP/i0 $TMP/i1 | sort -rn | head -12 >> $OUT
log ""
log "== cpuidle by CPU and state: entries, residency, too deep (above), too shallow (below)"
awk 'NR==FNR{u[$1" "$2]=$4;t[$1" "$2]=$5;a[$1" "$2]=$6;b[$1" "$2]=$7;next}{k=$1" "$2;du=$4-u[k]; if(du>0) printf "cpu%s %-14s %7d x %8.1fs  above %3.0f%%  below %3.0f%%\n",$1,$3,du,($5-t[k])/1e6,100*($6-a[k])/du,100*($7-b[k])/du}' $TMP/c0 $TMP/c1 >> $OUT
log ""
log "== Android alarms that woke the phone (from dumpsys alarm)"
dumpsys alarm 2>/dev/null | sed -n '/Top Alarms:/,/^ *$/p' | head -12 >> $OUT
log ""
log "== Userspace wakelocks held now"
dumpsys power 2>/dev/null | sed -n '/Wake Locks: size=/,/^ *$/p' | head -12 >> $OUT
log ""
log "finished $(date '+%F %T')"
rm -rf $TMP

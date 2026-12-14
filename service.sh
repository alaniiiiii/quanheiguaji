#!/system/bin/sh
# 全黑挂机防烧 (quanheiguaji) v2.0
# 触发逻辑：只要【插电】就黑屏；拔电即恢复。不判断任何应用运行状态。
# 实现：display 保持 ON + 背光写 0 → 物理屏幕纯黑不发光，
#       但硬件 vsync 持续输出（游戏/自动化满速），且 ADB 截图、scrcpy 投屏画面完全正常。
# 停止：创建 disable 文件或删除本模块目录。

MODDIR=${0%/*}
LOG=$MODDIR/ska.log
DISABLE=$MODDIR/disable
BL=/sys/class/backlight/panel0-backlight/brightness
BLK=""
STAY=""

log() { echo "$(date '+%m-%d %H:%M:%S') $1" >> $LOG 2>/dev/null; }

if [ -f $LOG ] && [ $(/system/bin/wc -c < $LOG) -gt 65536 ]; then
  /system/bin/mv -f $LOG $LOG.old 2>/dev/null
fi

i=0
while [ "$(/system/bin/getprop sys.boot_completed)" != "1" ] && [ $i -lt 180 ]; do
  sleep 1
  i=$((i+1))
done
sleep 8

/system/bin/settings put system screen_brightness_mode 0
log "v2.0 init: brightness_mode=0"

while true; do
  if [ -f $DISABLE ]; then
    if [ "$BLK" == "on" ]; then
      echo 4 > $BL
      /system/bin/settings put system screen_brightness 1
      BLK=""
      log "disable file: restored"
    fi
    if [ "$STAY" == "3" ]; then
      /system/bin/settings put global stay_on_while_plugged_in 0
      STAY=""
    fi
    sleep 5
    continue
  fi

  ONLINE=$(/system/bin/cat /sys/class/power_supply/usb/online 2>/dev/null)

  if [ "$ONLINE" == "1" ]; then
    # 插电常亮，防止 display ON 被超时熄灭
    if [ "$STAY" != "3" ]; then
      /system/bin/settings put global stay_on_while_plugged_in 3
      STAY="3"
      log "stay_on=3 (plugged)"
    fi

    if [ "$BLK" != "on" ]; then
      ST=$(/system/bin/dumpsys display 2>/dev/null | /system/bin/grep -m1 'mScreenState=')
      case "$ST" in
        *OFF*) /system/bin/input keyevent 224; sleep 1 ;;
      esac
      echo 0 > $BL
      BLK="on"
      log "blackout (plugged, backlight=0)"
    else
      echo 0 > $BL
    fi
  else
    if [ "$BLK" == "on" ]; then
      echo 4 > $BL
      /system/bin/settings put system screen_brightness 1
      BLK=""
      log "restore (unplugged, backlight=4)"
    fi
    if [ "$STAY" == "3" ]; then
      /system/bin/settings put global stay_on_while_plugged_in 0
      STAY=""
      log "stay_on=0"
    fi
  fi
  sleep 2
done

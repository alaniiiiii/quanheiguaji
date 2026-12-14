#!/system/bin/sh
# 息屏保速 (ScreenKeepAlive) v1.6
# 原理：真息屏时显示硬件停止输出 vsync，Unity 渲染循环失去节拍，游戏降速 ~14%。
#       本模块在【插电 + AP 运行】时把「电源键息屏」转换为「display ON + 背光 0」：
#       - 背光直接写 /sys/class/backlight/panel0-backlight/brightness = 0（绕开系统最低亮度 4）
#       - 面板完全不发光，物理屏幕纯黑
#       - 硬件 vsync 持续输出，虚拟屏游戏保持满速（CL1 11.9s vs 真息屏 13.8s）
#       - ADB 截图 / AP 的 ImageReader 抓帧不受背光影响，画面正常
# 范围：仅【插电 + AP 进程存在】时生效。拔电或 AP 退出后立即恢复亮度并停止干预。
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

# 等待开机完成
i=0
while [ "$(/system/bin/getprop sys.boot_completed)" != "1" ] && [ $i -lt 180 ]; do
  sleep 1
  i=$((i+1))
done
sleep 8

# 关闭自动亮度：避免面板被系统自动调亮
/system/bin/settings put system screen_brightness_mode 0
log "v1.6 init: brightness_mode=0"

while true; do
  # 开关文件：存在则立即恢复并停止干预
  if [ -f $DISABLE ]; then
    if [ "$BLK" == "on" ]; then
      echo 4 > $BL
      BLK=""
      log "disable file: backlight restored"
    fi
    if [ "$STAY" == "3" ]; then
      /system/bin/settings put global stay_on_while_plugged_in 0
      STAY=""
    fi
    sleep 5
    continue
  fi

  ONLINE=$(/system/bin/cat /sys/class/power_supply/usb/online 2>/dev/null)
  APPID=$(/system/bin/pidof com.azurpilot.ghio 2>/dev/null)

  if [ "$ONLINE" == "1" ] && [ -n "$APPID" ]; then
    # 插电常亮：防止 display ON 状态被超时熄灭导致反复唤醒
    if [ "$STAY" != "3" ]; then
      /system/bin/settings put global stay_on_while_plugged_in 3
      STAY="3"
      log "stay_on=3 (plugged+ap)"
    fi

    ST=$(/system/bin/dumpsys display 2>/dev/null | /system/bin/grep -m1 'mScreenState=')
    case "$ST" in
      *OFF*)
        /system/bin/input keyevent 224
        sleep 1
        echo 0 > $BL
        [ "$BLK" != "on" ] && log "wake + backlight=0"
        BLK="on"
        ;;
      *ON*)
        # 持续压制背光，防止系统或应用把亮度调回
        [ "$BLK" == "on" ] && echo 0 > $BL
        ;;
    esac
  else
    # 拔电 或 AP 未运行：恢复亮度、恢复原生电源行为
    if [ "$BLK" == "on" ]; then
      echo 4 > $BL
      /system/bin/settings put system screen_brightness 1
      BLK=""
      log "restore: backlight=4 (plug/ap off)"
    fi
    if [ "$STAY" == "3" ]; then
      /system/bin/settings put global stay_on_while_plugged_in 0
      STAY=""
      log "stay_on=0"
    fi
  fi
  sleep 2
done

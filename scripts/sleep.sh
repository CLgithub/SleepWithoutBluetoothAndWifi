#!/bin/bash
# 休眠时执行（安装为 ~/.sleep）：仅在使用电池时关闭蓝牙和 Wi-Fi，并记录日志
LOG="$HOME/Library/Logs/sleepwatcher.log"
STATE="$HOME/.sleepwatcher-state"   # 记录关掉了哪些；存在 = 还没恢复
TAG=${TAG:-sleep}   # 由 ~/.unplug 调用时为 unplug

# blueutil 路径（Apple Silicon: /opt/homebrew，Intel: /usr/local）
for p in /opt/homebrew/bin/blueutil /usr/local/bin/blueutil; do [ -x "$p" ] && BLUEUTIL=$p && break; done
# Wi-Fi 设备名（通常是 en0）
WIFI_DEV=$(networksetup -listallhardwareports | awk '/Hardware Port: (Wi-Fi|AirPort)/{getline; print $2; exit}')
WIFI_DEV=${WIFI_DEV:-en0}

# 日志超过 1MB 时轮转一次
[ -f "$LOG" ] && [ "$(stat -f%z "$LOG")" -gt 1048576 ] && mv "$LOG" "$LOG.1"
log()   { echo "$(date '+%Y-%m-%d %H:%M:%S') [$TAG] $*" >> "$LOG"; }
bt()    { case "$($BLUEUTIL -p 2>&1)" in 1) echo 开;; 0) echo 关;; *) echo "未知($($BLUEUTIL -p 2>&1))";; esac; }
wifi()  { case "$(networksetup -getairportpower "$WIFI_DEV" | awk '{print $NF}')" in On) echo 开;; Off) echo 关;; *) echo 未知;; esac; }
power() { pmset -g batt | head -1 | sed -E "s/.*'(.*)'.*/\1/"; }

PWR=$(power); BT=$(bt); WIFI=$(wifi)
[ "$TAG" = unplug ] && EVENT="断开电源(屏幕未亮)" || EVENT="进入休眠"
log "===== $EVENT  电源=$PWR  蓝牙=$BT  Wi-Fi=$WIFI"

# 后台醒来（DarkWake）后再次入睡：之前关掉的还没恢复，保持原样，不覆盖记录
if [ -f "$STATE" ]; then
	log "上次关闭的尚未恢复（后台醒来），保持关闭"
	exit 0
fi

if [ "$PWR" != "Battery Power" ]; then
	log "使用外接电源，跳过关闭"
	exit 0
fi

: > "$STATE"
if [ "$BT" = 开 ]; then
	$BLUEUTIL -p 0; rc=$?
	echo bt >> "$STATE"
	log "关闭蓝牙   exit=$rc  -> 蓝牙=$(bt)"
else
	log "蓝牙本来就是关的，跳过"
fi

if [ "$WIFI" = 开 ]; then
	networksetup -setairportpower "$WIFI_DEV" off; rc=$?
	echo wifi >> "$STATE"
	log "关闭 Wi-Fi exit=$rc  -> Wi-Fi=$(wifi)"
else
	log "Wi-Fi 本来就是关的，跳过"
fi

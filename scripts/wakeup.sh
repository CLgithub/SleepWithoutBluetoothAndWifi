#!/bin/bash
# 唤醒时执行（安装为 ~/.wakeup）：恢复休眠时由 ~/.sleep 关掉的蓝牙 / Wi-Fi，条件是「亮屏」或「接着外接电源」
# 用电池且后台醒来（DarkWake，如在背包里）时不恢复；之后若亮屏或插上电源，再恢复
LOG="$HOME/Library/Logs/sleepwatcher.log"
STATE="$HOME/.sleepwatcher-state"
TAG=${TAG:-wake}    # 由 ~/.plug 调用时为 plug

for p in /opt/homebrew/bin/blueutil /usr/local/bin/blueutil; do [ -x "$p" ] && BLUEUTIL=$p && break; done
WIFI_DEV=$(networksetup -listallhardwareports | awk '/Hardware Port: (Wi-Fi|AirPort)/{getline; print $2; exit}')
WIFI_DEV=${WIFI_DEV:-en0}

[ -f "$LOG" ] && [ "$(stat -f%z "$LOG")" -gt 1048576 ] && mv "$LOG" "$LOG.1"
log()   { echo "$(date '+%Y-%m-%d %H:%M:%S') [$TAG] $*" >> "$LOG"; }
bt()    { case "$($BLUEUTIL -p 2>&1)" in 1) echo 开;; 0) echo 关;; *) echo "未知($($BLUEUTIL -p 2>&1))";; esac; }
wifi()  { case "$(networksetup -getairportpower "$WIFI_DEV" | awk '{print $NF}')" in On) echo 开;; Off) echo 关;; *) echo 未知;; esac; }
power() { pmset -g batt | head -1 | sed -E "s/.*'(.*)'.*/\1/"; }
# 完全唤醒时系统能力包含 Graphics；后台醒来时没有
fullwake() { pmset -g systemstate | head -1 | grep -q Graphics; }
onac()     { [ "$(power)" = "AC Power" ]; }

restore() {
	# 原子地认领记录文件，避免重复恢复
	mv "$STATE" "$STATE.restoring" 2>/dev/null || return 0
	if grep -qx bt "$STATE.restoring"; then
		$BLUEUTIL -p 1; rc=$?
		log "打开蓝牙   exit=$rc  -> 蓝牙=$(bt)"
	fi
	if grep -qx wifi "$STATE.restoring"; then
		# 每秒尝试一次，直到 Wi-Fi 打开
		n=0
		until networksetup -getairportpower "$WIFI_DEV" | grep On > /dev/null
		do
			networksetup -setairportpower "$WIFI_DEV" on
			n=$((n+1))
			sleep 1
		done
		log "打开 Wi-Fi 尝试${n}次     -> Wi-Fi=$(wifi)"
	fi
	rm -f "$STATE.restoring"
}

if fullwake; then MODE=亮屏; else MODE=后台; fi
[ "$TAG" = plug ] && EVENT="接上电源($MODE)" || EVENT="唤醒($MODE)"
log "===== $EVENT  电源=$(power)  蓝牙=$(bt)  Wi-Fi=$(wifi)"

if [ ! -f "$STATE" ]; then
	log "休眠时没有关闭任何东西，无需恢复"
	exit 0
fi

if [ "$MODE" = 亮屏 ] || onac; then
	[ "$MODE" = 亮屏 ] || log "接着外接电源，恢复"
	restore
	exit 0
fi

log "用电池后台醒来，暂不恢复；若随后亮屏或插上电源再恢复"
# 后台等待：亮屏或插上电源则恢复；系统重新入睡（时钟跳变）则退出，交给下次唤醒处理
(
	start=$(date +%s); last=$start
	while :; do
		if fullwake || onac; then
			log "检测到亮屏或外接电源，开始恢复"
			restore
			exit 0
		fi
		sleep 2
		now=$(date +%s)
		[ $((now - last)) -gt 15 ] && exit 0          # 期间系统睡过了
		if [ $((now - start)) -gt 1800 ]; then
			log "后台醒来 30 分钟仍未亮屏或插电，停止等待"
			exit 0
		fi
		last=$now
	done
) </dev/null >/dev/null 2>&1 &
disown

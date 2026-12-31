#!/bin/bash
# 拔掉电源 / 断电时执行（安装为 ~/.unplug，由 sleepwatcher -U 调用）
# 没在使用（休眠中、后台醒来，或正在从亮屏转入后台醒来）→ 按「用电池休眠」处理，立即关闭 Wi-Fi 和蓝牙
# 正在使用（亮屏）→ 不处理
LOG="$HOME/Library/Logs/sleepwatcher.log"
sleep 1   # 等电源状态更新

# 系统最近一次休眠/唤醒状态变化（pmset -g log 的最后一条 Sleep / Wake / DarkWake 记录）
LAST=$(pmset -g log | grep -E '^\S+ \S+ \S+ +(Sleep|Wake|DarkWake) ' | grep -v 'Wake Requests' | tail -1)
LAST_TYPE=$(echo "$LAST" | awk '{print $4}')
LAST_DESC=$(echo "$LAST" | awk -F'\t' '{print $2}' | sed -E 's/ *:.*//' | cut -c1-40)

# 正在使用 = 最近一次变化是「完全唤醒」(Wake)，并且系统当前有图形能力
# 只看 Graphics 不可靠：刚从亮屏转入后台醒来时，系统仍会报告 Graphics
# 读不到日志时退回只看 Graphics，避免在使用中误关
if pmset -g systemstate | head -1 | grep -q Graphics && { [ "$LAST_TYPE" = Wake ] || [ -z "$LAST_TYPE" ]; }; then
	echo "$(date '+%Y-%m-%d %H:%M:%S') [unplug] 断开电源，正在使用（最近状态: ${LAST_DESC}），不处理" >> "$LOG"
	exit 0
fi
echo "$(date '+%Y-%m-%d %H:%M:%S') [unplug] 断开电源，没在使用（最近状态: ${LAST_DESC}）" >> "$LOG"
TAG=unplug exec "$HOME/.sleep"

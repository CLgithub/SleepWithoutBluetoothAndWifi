#!/bin/bash
# 拔掉电源 / 断电时执行（安装为 ~/.unplug，由第二个 sleepwatcher 实例 -U 调用）
# 屏幕没亮（后台醒来或休眠中）→ 按「用电池休眠」处理，立即关闭 Wi-Fi 和蓝牙
# 屏幕亮着（正在使用）→ 不处理
LOG="$HOME/Library/Logs/sleepwatcher.log"
sleep 1   # 等电源状态更新
if pmset -g systemstate | head -1 | grep -q Graphics; then
	echo "$(date '+%Y-%m-%d %H:%M:%S') [unplug] 断开电源，屏幕亮着（正在使用），不处理" >> "$LOG"
	exit 0
fi
TAG=unplug exec "$HOME/.sleep"

#!/bin/bash
# 接上电源时执行（安装为 ~/.plug，由第二个 sleepwatcher 实例 -P 调用）
# 若之前因用电池而关闭了 Wi-Fi / 蓝牙，接着电源即恢复（即使屏幕没亮）
sleep 1   # 等电源状态更新
TAG=plug exec "$HOME/.wakeup"

#!/bin/bash
# 在局域网内的另一台 Linux 机器上运行：远程唤醒休眠中的 Mac
#
# 网络唤醒包（magic packet）只会让 Mac「后台醒来」（DarkWake，不亮屏），
# 约 45 秒后它会自己睡回去。所以发完唤醒包后，要趁这段时间用 SSH 连上，
# 执行 `caffeinate -u`（声明有用户活动），让 Mac 变成完全唤醒。
#
# 准备：
#   1. Mac 开启「远程登录」（SSH），且接着外接电源时 Wi-Fi 不被关闭（本项目的默认行为）
#   2. 本机安装 wakeonlan：sudo apt install wakeonlan
#   3. 配置 SSH 免密登录：ssh-copy-id <用户名>@<Mac 的 IP>
#   4. 在路由器里给 Mac 绑定固定 IP；Mac 的「私有 Wi-Fi 地址」设为「固定」或「关闭」
#
# 填写下面三项（Mac 上用 `ifconfig en0 | grep ether` 查看 MAC 地址）
MAC=aa:bb:cc:dd:ee:ff
IP=192.168.1.100
USER_ON_MAC=yourname
BROADCAST=${IP%.*}.255

wakeonlan -i "$BROADCAST" "$MAC"
# 最多等约 40 次，连上就让它完全唤醒
for i in $(seq 40); do
	ssh -o ConnectTimeout=3 -o BatchMode=yes "$USER_ON_MAC@$IP" 'caffeinate -u -t 5' && { echo "已唤醒"; exit 0; }
	sleep 1
done
echo "唤醒失败"; exit 1

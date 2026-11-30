#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo  -e "\033[36m [Info] \033[0m蓝牙控制服务安装中..."
echo  -e "\033[36m [Info] \033[0m我们需要root权限来修改一些配置文件，请授权..."
#安装blueutil
sudo mkdir -p /usr/local/bin
sudo cp ./blueutil/2.7.0/bin/blueutil  /usr/local/bin
sudo xattr -rc /usr/local/bin/blueutil
sudo chmod 777 /usr/local/bin/blueutil
echo -e "\033[32m [OK] \033[0m蓝牙控制服务安装完成..."

echo  -e "\033[36m [Info] \033[0m睡眠监听服务安装中..."
#安装sleepwatcher
sudo mkdir -p /usr/local/sbin /usr/local/share/man/man8
sudo cp ./sleepwatcher/2.2.1/sbin/sleepwatcher /usr/local/sbin
sudo xattr -rc /usr/local/sbin/sleepwatcher
sudo chmod 777 /usr/local/sbin/sleepwatcher
sudo cp ./sleepwatcher/2.2.1/share/man/man8/sleepwatcher.8 /usr/local/share/man/man8
sudo cp ./sleepwatcher/2.2.1/de.bernhard-baehr.sleepwatcher-20compatibility-localuser.plist /Library/LaunchAgents/de.bernhard-baehr.sleepwatcher-20compatibility-localuser.plist 
echo -e "\033[32m [OK] \033[0m睡眠监听服务安装完成..."
#后续操作
cd ~
echo  -e "\033[36m [Info] \033[0m写入新的配置文件（已有的会备份为 .bak.时间）..."
for f in sleep wakeup; do
	[ -f ".$f" ] && cp ".$f" ".$f.bak.$(date +%Y%m%d%H%M%S)"
	sudo rm -f ".$f"
	cp "$SCRIPT_DIR/scripts/$f.sh" ".$f"
	chmod 755 ".$f"
done
#启动服务
sudo launchctl load /Library/LaunchAgents/de.bernhard-baehr.sleepwatcher-20compatibility-localuser.plist

echo -e "\033[32m [OK] \033[0m服务已启动，请尝试睡眠..."
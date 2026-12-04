#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
which "brew" > /dev/null
if [ $? -eq 0 ]
then
	echo -e "\033[32m [OK] \033[0m已安装brew"
else
	echo -e "\033[33m [Warn] \033[0m未安装brew 请运行brew_install文件安装"
   exit
fi

echo  -e "\033[36m [Info] \033[0m蓝牙控制服务安装中..."
#安装blueutil
brew install blueutil
brew unlink blueutil && brew link --overwrite blueutil
if [ $? -eq 0 ]
then
	echo -e "\033[32m [OK] \033[0m蓝牙控制服务安装完成..."
else
	echo -e "\033[31m [Err] \033[0m蓝牙控制服务安装失败...."
   	exit
fi
echo  -e "\033[36m [Info] \033[0m睡眠监听服务安装中..."
#安装sleepwatcher
brew install sleepwatcher
if [ $? -eq 0 ]
then
	echo -e "\033[32m [OK] \033[0m睡眠监听服务安装完成..."
else
	echo -e "\033[31m [Err] \033[0m睡眠监听服务安装失败...."
   	exit
fi
echo  -e "\033[36m [Info] \033[0m我们需要root权限来修改一些配置文件，请授权..."
#后续操作
cd ~
echo  -e "\033[36m [Info] \033[0m写入新的配置文件（已有的会备份为 .bak.时间）..."
for f in sleep wakeup unplug plug; do
	[ -f ".$f" ] && cp ".$f" ".$f.bak.$(date +%Y%m%d%H%M%S)"
	sudo rm -f ".$f"
	cp "$SCRIPT_DIR/scripts/$f.sh" ".$f"
	chmod 755 ".$f"
done
sudo pmset schedule cancelall
SLEEPWATCHER="$(brew --prefix)/opt/sleepwatcher/sbin/sleepwatcher"
# 第二个 sleepwatcher 实例：监听拔插电源（sleepwatcher 不会在「后台醒来 → 再次入睡」时调用 ~/.sleep，
# 后台醒来或休眠中断电时要靠它关闭 Wi-Fi / 蓝牙）
PLIST="$HOME/Library/LaunchAgents/local.sleepwatcher-power.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>local.sleepwatcher-power</string>
	<key>ProgramArguments</key>
	<array>
		<string>$SLEEPWATCHER</string>
		<string>-V</string>
		<string>-U</string>
		<string>$HOME/.unplug</string>
		<string>-P</string>
		<string>$HOME/.plug</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
</dict>
</plist>
PLISTEOF
launchctl bootout gui/$(id -u)/local.sleepwatcher-power 2>/dev/null
launchctl bootstrap gui/$(id -u) "$PLIST"
#启动服务
if ps -ef|grep "sleepwatcher"|egrep -v grep >/dev/null
then
        brew services restart sleepwatcher

else
        brew services start sleepwatcher
fi

if [ $? -eq 0 ]
then
	echo -e "\033[32m [OK] \033[0m服务已启动，请尝试睡眠..."
else
	echo -e "\033[31m [Err] \033[0m服务启动失败...."
fi
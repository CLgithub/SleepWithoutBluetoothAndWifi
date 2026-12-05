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
echo -e "\033[32m [OK] \033[0m睡眠监听服务安装完成..."
#后续操作
cd ~
echo  -e "\033[36m [Info] \033[0m写入新的配置文件（已有的会备份为 .bak.时间）..."
for f in sleep wakeup unplug plug; do
	[ -f ".$f" ] && cp ".$f" ".$f.bak.$(date +%Y%m%d%H%M%S)"
	sudo rm -f ".$f"
	cp "$SCRIPT_DIR/scripts/$f.sh" ".$f"
	chmod 755 ".$f"
done
SLEEPWATCHER=/usr/local/sbin/sleepwatcher
# 只运行一个 sleepwatcher，同时监听：进入休眠(-s)、唤醒(-w)、拔掉电源(-U)、接上电源(-P)
# （拔插电源的监听用于弥补「后台醒来 → 再次入睡」时 sleepwatcher 不调用 ~/.sleep 的问题）
echo  -e "\033[36m [Info] \033[0m注册睡眠监听服务..."
sudo launchctl unload /Library/LaunchAgents/de.bernhard-baehr.sleepwatcher-20compatibility-localuser.plist 2>/dev/null   # 旧版本的实例
sudo rm -f /Library/LaunchAgents/de.bernhard-baehr.sleepwatcher-20compatibility-localuser.plist
launchctl bootout gui/$(id -u)/local.sleepwatcher-power 2>/dev/null   # 旧版本的第二个实例
rm -f "$HOME/Library/LaunchAgents/local.sleepwatcher-power.plist"
PLIST="$HOME/Library/LaunchAgents/local.sleepwatcher.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>local.sleepwatcher</string>
	<key>ProgramArguments</key>
	<array>
		<string>$SLEEPWATCHER</string>
		<string>-V</string>
		<string>-s</string>
		<string>$HOME/.sleep</string>
		<string>-w</string>
		<string>$HOME/.wakeup</string>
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
launchctl bootout gui/$(id -u)/local.sleepwatcher 2>/dev/null
launchctl bootstrap gui/$(id -u) "$PLIST"
if [ $? -eq 0 ]
then
	echo -e "\033[32m [OK] \033[0m服务已启动，请尝试睡眠..."
else
	echo -e "\033[31m [Err] \033[0m服务启动失败...."
fi

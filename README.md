
<p align="center">
<img src="https://socialify.git.ci/dreamncn/SleepWithoutBluetoothAndWifi/image?description=1&descriptionEditable=Mac%E4%B8%8B%E7%9D%A1%E7%9C%A0%E5%85%B3%E9%97%ADWIFI%E5%92%8C%E8%93%9D%E7%89%99&forks=1&issues=1&language=1&name=1&pattern=Brick%20Wall&pulls=1&stargazers=1&theme=Light">
</p>

## 简介

这是MAC下一个睡眠自动关闭蓝牙WIFI，睡醒自动开启蓝牙WIFI的脚本

只需执行一次该脚本即可实现睡眠关闭蓝牙WIFI功能

> 本仓库 fork 自 [dreamncn/SleepWithoutBluetoothAndWifi](https://github.com/dreamncn/SleepWithoutBluetoothAndWifi)，在原版基础上做了以下改进：
>
> - **只在使用电池时关闭**：接着外接电源休眠时，Wi-Fi 和蓝牙保持开启（方便局域网远程唤醒）
> - **后台醒来不恢复**：用电池休眠时，系统的后台醒来（DarkWake，例如放在背包里）不会打开 Wi-Fi 和蓝牙；只有亮屏或插上电源时才恢复
> - **后台醒来或休眠中断电也会关闭**：额外监听拔插电源，弥补 sleepwatcher 在后台醒来后再入睡时不调用脚本的问题
> - **只恢复自己关掉的**：休眠前手动关掉的 Wi-Fi / 蓝牙，唤醒后不会被强行打开
> - **日志**：每次休眠 / 唤醒都记录到 `~/Library/Logs/sleepwatcher.log`
> - **兼容 Apple Silicon**：自动查找 blueutil 路径（`/opt/homebrew` 或 `/usr/local`），自动识别 Wi-Fi 设备名
> - 附带局域网远程唤醒 Mac 的脚本 [`extras/wakemac.sh`](extras/wakemac.sh)

> 可能需要关闭SIP才能正常使用

## 安装

> 你可以选择使用brew和没有brew的安装方法，两者选其一即可。

### brew（**推荐**）

```sh
git clone https://github.com/CLgithub/SleepWithoutBluetoothAndWifi
cd SleepWithoutBluetoothAndWifi
chmod +x ./install.sh
./install.sh
```

### 没有brew

```sh
 git clone https://github.com/CLgithub/SleepWithoutBluetoothAndWifi
 cd SleepWithoutBluetoothAndWifi
 chmod +x ./install-without-brew.sh
 ./install-without-brew.sh
```

### 授权蓝牙控制器

> 安装完成后您可能需要手动授权才能使用
>
> 请解锁后手动勾上sleepwatcher

![image-20220422213555172](https://cdn.jsdelivr.net/gh/dreamncn/picBed@master/uPic/2022_04_22_21_35_55_1650634555_1650634555670_01k29l.png)

### 蓝牙无法开关？

在较新的 macOS 上，`blueutil` 没有蓝牙权限时**不会报错**，而是静默失败：

- `blueutil -p` 永远输出 `0`（即使蓝牙实际是开着的）
- `blueutil -p 0` / `blueutil -p 1` 没有任何效果
- `blueutil --paired` 输出为空

解决方法：在「系统设置 → 隐私与安全性 → 蓝牙」中，

- 勾选（或用 `+` 添加）`sleepwatcher`，休眠/唤醒时才能控制蓝牙
- 如果要在终端里手动测试 `blueutil`，还需要勾选你使用的终端 App（如 终端 / iTerm），然后**完全退出并重新打开终端**

可以用 `system_profiler SPBluetoothDataType | grep State` 查看蓝牙的真实状态，与 `blueutil -p` 的输出对比。

## 工作方式

| 情况 | 行为 |
|---|---|
| 接着外接电源休眠 | 不关闭 Wi-Fi / 蓝牙 |
| 用电池休眠 | 关闭开着的 Wi-Fi / 蓝牙，并记录到 `~/.sleepwatcher-state` |
| 用电池时系统后台醒来（DarkWake） | 不恢复，保持关闭 |
| 亮屏唤醒，或醒来时接着外接电源 | 恢复休眠时关掉的 Wi-Fi / 蓝牙 |
| 屏幕没亮时（后台醒来或休眠中）拔掉电源 / 断电 | 立即关闭（`[unplug]`） |
| 屏幕没亮时插上电源 | 立即恢复（`[plug]`），在家即可远程唤醒 |
| 正在使用（屏幕亮着）时拔插电源 | 不处理 |

判断「亮屏」使用 `pmset -g systemstate`：完全唤醒时系统能力包含 `Graphics`，后台醒来时没有。

### 为什么还要监听拔插电源

sleepwatcher 只在「完全唤醒 ↔ 休眠」切换时调用 `~/.sleep` / `~/.wakeup`，**「后台醒来 → 再次入睡」不会调用**。如果 Mac 在后台醒来期间（或休眠中被叫醒时）断电，切到电池后 Wi-Fi / 蓝牙不会被关闭，Mac 可能被 Wi-Fi 收到的网络包反复叫醒（实测每小时约 220 次），几乎一直醒着耗电。

因此安装脚本注册的 sleepwatcher（LaunchAgent `~/Library/LaunchAgents/local.sleepwatcher.plist`，不再使用 `brew services`）同时监听四种事件：

| 文件 | 触发时机 | 作用 |
|---|---|---|
| `~/.sleep` | 进入休眠 | 用电池时关闭 |
| `~/.wakeup` | 唤醒 | 亮屏或接着电源时恢复 |
| `~/.unplug` | 拔掉电源 / 断电 | 没在使用时立即关闭（看 `pmset -g log` 最近一次状态变化：不是「完全唤醒」即视为没在使用；只看 `Graphics` 不可靠，刚从亮屏转入后台醒来时系统仍会报告 `Graphics`） |
| `~/.plug` | 接上电源 | 恢复之前关掉的 |

## 日志

```sh
tail -f ~/Library/Logs/sleepwatcher.log
```

```
2026-11-30 22:05:42 [sleep] ===== 进入休眠  电源=Battery Power  蓝牙=开  Wi-Fi=开
2026-11-30 22:05:43 [sleep] 关闭蓝牙   exit=0  -> 蓝牙=关
2026-11-30 22:05:43 [sleep] 关闭 Wi-Fi exit=0  -> Wi-Fi=关
2026-11-30 22:06:00 [wake] ===== 唤醒(亮屏)  电源=Battery Power  蓝牙=关  Wi-Fi=关
2026-11-30 22:06:00 [wake] 打开蓝牙   exit=0  -> 蓝牙=开
2026-11-30 22:06:01 [wake] 打开 Wi-Fi 尝试1次     -> Wi-Fi=开
```

日志超过 1MB 时会轮转到 `sleepwatcher.log.1`。系统层面的休眠 / 唤醒原因可以用 `pmset -g log` 查看。

## 建议的电源设置（可选）

用电池休眠时减少后台醒来（避免在背包里发热、耗电），只影响电池模式：

```sh
sudo pmset -b powernap 0       # 关闭电池模式下的 Power Nap
sudo pmset -b tcpkeepalive 0   # 关闭电池模式下的网络保持（休眠期间「查找」无法更新位置）
```

接着电源时延长闲置休眠时间（例如远程连接断开后 10 分钟才休眠）：

```sh
sudo pmset -c sleep 10
```

## 局域网远程唤醒

接着外接电源休眠时 Wi-Fi 保持开启，可以从局域网内的另一台机器唤醒 Mac。注意：网络唤醒包只会让 Mac **后台醒来**（不亮屏），约 45 秒后它会自己睡回去，所以需要随后通过 SSH 执行 `caffeinate -u` 让它完全唤醒。[`extras/wakemac.sh`](extras/wakemac.sh) 把这两步合在一起，使用方法见脚本开头的注释。

在外网通过 Tailscale 等工具访问时，建议先登录家里的那台机器运行 `wakemac.sh`（走局域网），等 Mac 完全唤醒后再连接；后台醒来期间 Mac 上的 Tailscale 可能来不及重新连上。也可以在 `~/.ssh/config` 中用跳板机一步完成：

```
Host mac
    HostName <Mac 的局域网 IP>
    User <Mac 用户名>
    ProxyCommand ssh <家里的 Linux 机器> '~/wakemac.sh >&2 && nc %h %p'
```

## 休眠相关排查

**接着电源时，后台醒来一挂就是一小时？** 用 `pmset -g assertions` 查看是谁在阻止休眠。如果是：

```
dasd  BackgroundTask "DASActivity:...com.apple.Safari.SafeBrowsing.BrowsingDatabases.Update"
```

说明 Safari 的「安全浏览」数据库更新连不上服务器（`proxy.safebrowsing.apple`），每次都要等约 1 小时超时。解决：让代理 / VPN 放行 `*.safebrowsing.apple`，或在 Safari → 设置 → 安全 中取消「访问欺诈网站时发出警告」，然后**重启 Mac**（负责更新的后台服务受 SIP 保护，无法单独重启）。

**屏幕共享连着时不会休眠**：接着电源时，屏幕共享会话会阻止一切休眠（包括手动点「睡眠」），需在控制端完全退出「屏幕共享」（⌘Q）后才会开始计时。

**查看系统层面的休眠 / 唤醒原因**：`pmset -g log | grep -E " (Sleep|Wake|DarkWake) "`

## 卸载

```
 cd SleepWithoutBluetoothAndWifi
 chmod +x ./uninstall.sh
 ./uninstall.sh
```

## 其他

安装完成后你可以直接删除 `SleepWithoutBluetoothAndWifi`这个文件夹，卸载的时候再下载这个`uninstall.sh`这个文件来卸载。

## 授权

GPL3.0
# 弹窗与跳转拦截 3.5.0 · Popup & Redirect Killer

一个纯 PowerShell 的小工具：每 2 秒扫一遍桌面窗口，标题 / 类名 / 进程名命中规则的，用正常的 `WM_CLOSE` 关掉。不装驱动、不改系统、不强杀进程。

> 3.0：桌面弹窗用 PowerShell 关窗口；网页自动跳转、自动弹窗用浏览器扩展拦（桌面 Chromium / 安卓 Kiwi / 安卓 Firefox 都能跑）。
>
> Since 2.0: a PowerShell window killer for desktop popups + a browser extension that stops auto-redirects and self-opening tabs.

## 两半，各管一边

| 一半 | 管什么 | 装在哪 |
|---|---|---|
| `popup-killer.ps1` | 桌面软件弹的「今日热点」「迷你首页」 | 本机，双击就跑 |
| `extension/` | 网页自动弹窗、meta 跳转、A 站秒跳 B 站 | 浏览器加载解压扩展 |

## 它解决什么

国产软件（输入法、压缩包、播放器、安全卫士……）常年在右下角弹「今日热点」「资讯」「迷你首页」这类窗口。它们不是网页，浏览器插件拦不到；它们又会一直冒出来，手动关不完。

这个脚本只做一件事：**看到就关。** 每次关了什么，都记在 `popup-killer.log` 里。

## 它不解决什么

- **网页里的广告**（页面横幅、浮层）：那是 hosts / 浏览器扩展的活。
- **开机就弹、还没进桌面就弹的**：那是启动项或计划任务，要单独清。

## 3.5 更新

- `安装方案/` 三个独立包：A 装到本机（推荐）、B 免安装启动、C 固定盘符
- 解决「换 USB 口盘符变化 → 扩展失效」这个对非技术用户致命的问题
- 每个包自带完整 extension，可直接整包拷给别人

## 3.4.5 更新

- 新增 `-WatchNew` 学习模式：只记录启动后新出现的小窗口，**不关闭**，攒 `candidates.txt`
- 新增 `采纳候选.cmd`：把候选一次性写进 `rules.txt`，之后同类弹窗直接被关
- 明确不做"猜着自动关陌生窗口"：实测会误关正常程序的窗口，风险大于收益

## 手机上怎么用

桌面脚本移植不了，但**域名名单可以**。三条路写在 [MOBILE.md](MOBILE.md) 里，最省事的是安卓私人 DNS 填 `dns.adguard.com`。

导出好的名单：

- `dist/adblock-domains.txt` —— 纯域名，导进 Blokada / AdGuard
- `dist/adblock-hosts.txt` —— hosts 格式，可追加到系统 hosts

## 最省省的装法：一个快捷方式

Edge 156 之后，「加载解压缩的扩展」那条记录容易变成假启用（UI 显示开着、其实没加载）。绕开它的办法：

```
"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --load-extension="F:\adblock\extension"
```

把这段填进桌面快捷方式的「目标」，以后从这个图标开 Edge 就带着拦截。**别再点原来的 Edge 图标**——那个没拦截。

## 装扩展（2.0 新）

Edge：`edge://extensions` → 开发人员模式 → 加载解压缩的扩展 → 选 `extension` 文件夹
Chrome：`chrome://extensions` → 开发者模式 → 加载已解压的扩展程序 → 同一个文件夹

细节写在这里：[extension/README.md](extension/README.md)

## 用法（桌面那一半）

```
1. 双击「学习模式.cmd」，等 60 秒，看滚动出来的窗口列表
2. 找到广告那个，把它的进程名 / 标题抄进 rules.txt
3. 双击「启动拦截.cmd」，后台常驻
```

规则三种写法：

```ini
title:^今日热点|热点资讯     # 标题正则匹配
class:SomeAdWindowClass      # 窗口类名
proc:SogouCloud              # 进程名（最狠，慎用）
```

## 安全设计

- 系统进程（explorer、dwm、任务管理器、终端……）在 `$protected` 里，**永远不会被碰**。
- 关闭用 `WM_CLOSE`，等同于你点右上角 ×；程序可以弹「要保存吗」，不会被硬杀。
- 每个窗口 30 秒内只处理一次，不会反复轰炸。
- 先 `-DryRun` 只看不关，确认无误再常驻。

## 参数

```powershell
.\popup-killer.ps1 -Learn                 # 60 秒窗口侦察
.\popup-killer.ps1 -Once -DryRun          # 只跑一遍，只报不关
.\popup-killer.ps1                        # 常驻，默认每 2 秒
.\popup-killer.ps1 -Interval 5            # 改扫描间隔
.\popup-killer.ps1 -RuleFile .\my.txt     # 换规则文件
```

## 文件

| 文件 | 作用 |
|---|---|
| `popup-killer.ps1` | 主程序 |
| `rules.txt` | 规则 |
| `学习模式.cmd` | 侦察窗口 |
| `启动拦截.cmd` / `停止拦截.cmd` | 起停 |
| `安装开机自启.cmd` | 放进启动文件夹 |
| `popup-killer.log` | 关闭记录 |
| `extension/` | 浏览器扩展（反跳转，3.0 起跨浏览器/跨平台） |
| `extension/build.ps1` | 打包成 zip |
| `test/` | 本地测试台（弹窗、meta 跳转、JS 跳转） |

## 已知问题 / 注意

- 脚本是 UTF-8 带 BOM 保存的，Windows PowerShell 5.1 才不会把中文注释读成乱码。改动时别把 BOM 丢了。
- `class:Chrome_WidgetWin_0` 那条默认注释掉了：有些 Chrome 弹出小窗也用这个类名，可能误关。
- 误关了正常窗口？把那个进程名加进 `popup-killer.ps1` 的 `$protected`，或者删掉对应规则。

## License

MIT

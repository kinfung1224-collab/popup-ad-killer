# 弹窗与跳转拦截 · 浏览器扩展 3.4.0

一套代码，三个地方能跑：桌面 Chromium、安卓 Kiwi、安卓 Firefox。

## 桌面安装（最稳）

- Edge：`edge://extensions` → 开发人员模式 → 加载解压缩的扩展 → 选 `extension`
- Chrome：`chrome://extensions` → 开发者模式 → 加载已解压的扩展程序 → 同一个文件夹

## 安卓安装

安卓浏览器大多不认扩展。两条能走的路：

### A. Kiwi 浏览器（Chromium 内核，认 Chrome 扩展）

1. 装 [Kiwi Browser](https://kiwibrowser.com/)
2. 先打包：在电脑上跑 `extension/build.ps1`，得到 `dist/popup-jump-killer-chromium.zip`
3. 把 zip 传到手机，Kiwi → 菜单 → 扩展 → 从文件安装

### B. Firefox 安卓（认自家扩展，需要"收藏集"）

1. 装 Firefox Nightly 或 Beta
2. 设置 → 关于 → 连点 logo 五次 → 出现「自定义附加组件收藏集」
3. 在 addons.mozilla.org 建一个收藏集，把 `dist/popup-jump-killer-firefox.zip` 上传成 unlisted 版本，拿到 collection 的 owner/name 填进去
4. 重启后在扩展列表里启用

> 这一步有点绕，是因为 Firefox 安卓不允许随便装本地 xpi。懒的话走下面 C。

### C. 不装扩展也能拦大半（推荐先试这个）

安卓 9 以上：设置 → 网络和互联网 → 私人 DNS → 填 `dns.adguard.com`

域名在解析层就被掐掉，**跳转目标根本加载不出来**——这比事后拉回更彻底，而且 App 里的广告也管用。

## 它怎么拦「A 站自动跳 B 站」

1. **meta refresh 直接删**：页面加载前就被掐掉
2. **非点击触发的 `window.open` 拒绝**：广告弹窗主要靠这条
3. **4 秒内从白名单站落到陌生域名 → 自动回退**

## 改白名单

`background.js` 顶部 `allowHosts` / `blockHosts`，改完在扩展页点「重新加载」。

## 打包

```powershell
.\build.ps1            # Chromium 版
.\build.ps1 -Firefox   # Firefox 版（换 manifest）
```

## 老实说的限制

- JS 跳转只能**事后回退**，会闪一下白；想「根本不加载」只能靠 DNS。
- 站内跳转不拦。
- Firefox 安卓的路径要动 addons.mozilla.org，属于一次性麻烦。

## 两个坑（3.1 修的）

### 坑一：改了 `window.open` 还是照样弹

内容脚本跑在**隔离世界**，改 `window.open` 只改到自己那一份，页面自己的脚本照用原生的。
修法：内容脚本里注入一个 `inject.js` 到页面主世界（MAIN world）再改。所以 `manifest` 里要有 `web_accessible_resources`。

### 坑二：Edge 里显示「已启用」，其实没生效

手动装的解压扩展，如果它依赖的文件夹被移动/删除过，Edge 里的那条记录会**坏掉**：UI 还显示已启用、按钮能点，但实际没加载。表现就是弹窗照样弹。

两条修法：

1. 扩展页「删除」→ 重新「加载解压缩的扩展」，**选到有 `manifest.json` 的那一层**（选到上一层会报「找不到文件」）。
2. 或者用启动参数强制加载（不碰 UI）：

```
"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --load-extension="F:\adblock\extension"
```

在桌面建个快捷方式，把上面这串填进「目标」，以后从这个图标开 Edge 就带着拦截。

> 注意：参数加载只对这一次启动有效；不加参数地再开 Edge，就是干净的、没有拦截。

## 怎么确认它到底在不在干活

别信 UI。看行为：打开测试页 `test/` 里的第二条，1 秒后还停在原地 = 在干活；跳走了 = 没加载。

## 已知未验证（3.1.3 当前状态）

- **自动弹窗拦截**：验证过能用。
- **meta 刷新拦截**：代码在 `content.js` 里（`document_start` 删 meta + MutationObserver），但在 Edge 156 上反复测，**仍有跳走的情况**，原因未定位（怀疑是内容脚本没注入，而不是逻辑错）。
- `inject.js` 的 `window.open` 覆盖：注入成功时有效（日志里能看到 `__hook`）。

没验证通过的东西，不要当成"已修好"。

## 3.3 改成主流做法：规则库，不是自己手写规则

之前是自己写"看到就关"的逻辑，跟浏览器较劲。成熟的广告拦截扩展（uBlock Origin、AdGuard）都不这么干，它们用的是：

1. **静态规则库**：几千条已知广告/跳转域名，交给浏览器内核层（declarativeNetRequest）去拦，不经 JS，不受注入时机影响；
2. 只有"弹窗"这种需要页面上下文的，才用内容脚本；
3. 规则库来自社区维护的公开列表，定期更新，不靠人肉加规则。

3.3 照这个改了：

- `rules/adblock.json`：2000 条域名规则，来自 **Peter Lowe's Ad and tracking server list**（[pgl.yoyo.org](https://pgl.yoyo.org/adservers/)，公开、免费）
- `manifest.json` 里挂 `declarative_net_request`，由浏览器内核执行，比脚本快也稳
- 原来的 window.open / 回退逻辑保留，作为兜底

规则文件是生成出来的，要更新就重新拉一次列表。

## 3.4 定版：保留什么、放弃什么

| 能力 | 状态 |
|---|---|
| 桌面软件弹窗（PowerShell 那一半） | ✅ 实测通过 |
| 网页自动弹窗（window.open） | ✅ 实测通过 |
| 2000 条广告域名规则（declarativeNetRequest） | ✅ 实测通过（对照测试：本机图 ok、广告域名被拦） |
| meta / JS 自动跳转 | ❌ 放弃，见下 |

**为什么放弃 meta 跳转**：浏览器解析到 `meta refresh` 就自己排了跳转定时器，事后删标签不取消；JS 跳转（`location.href=`）浏览器根本不给第三方拦。真正的解法在 DNS 层（例如把设备 DNS 设为 `dns.adguard.com`），不在这层。

## 维护提醒

手动装的解压扩展，**改文件或升版本后需要在扩展页点一次「重新加载」**，否则可能显示已启用但实际跑旧代码，甚至被标成失效。

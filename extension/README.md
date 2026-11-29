# 弹窗与跳转拦截 · 浏览器扩展 3.0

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

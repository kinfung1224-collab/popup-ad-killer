# 验收记录（原始日志）

测试环境：Windows 11 22631 · Edge 156 · 2026-11-29 夜

下面是把 `popup-killer.log` 原样贴出来，包括**误杀的那两条**，不删。

```
[2026-11-29 22:20:17] CLOSE HIT=title proc=powershell class=WindowsForms10.Window.8.app.0.3b497b_r9_ad1 420x300 title=广告测试弹窗
[2026-11-29 23:16:12] CLOSE HIT=title proc=powershell class=WindowsForms10.Window.8.app.0.3b497b_r9_ad1 420x300 title=今日热点推送 · 广告测试
[2026-11-29 23:18:21] CLOSE HIT=title proc=powershell class=WindowsForms10.Window.8.app.0.2ab7274_r9_ad1 480x320 title=【广告】限时秒杀 3 折起
[2026-11-29 23:27:44] CLOSE HIT=title proc=powershell class=WindowsForms10.Window.8.app.0.25e60c9_r9_ad1 420x300 title=今日热点 · 立即查看
[2026-11-29 23:42:00] CLOSE HIT=auto proc=powershell class=WindowsForms10.Window.8.app.0.a22616_r9_ad1 700x480 title=主程序窗口-测试
[2026-11-29 23:42:00] CLOSE HIT=auto proc=Nexus class=ThunderRT5Form 956x249 title=NxDock
```

## 怎么读这份日志

| 行 | 含义 |
|---|---|
| 前四条 `HIT=title` | 靠标题规则命中，关掉了四个模拟广告窗，**这是预期行为** |
| 第五、六条 `HIT=auto` | 靠"未知弹窗"启发式命中，**这是误杀**：关掉了测试主窗口和一个正常软件（Nexus） |

最后两条正是放弃"猜着自动关陌生窗口"的直接原因。日志留着，是因为**失败记录比成功记录更有用**。

## 其它已验证项（不带日志，靠对照实验）

- **域名规则**：同一页面里，本机图片加载成功（`ok_ctl`），广告域名图片被拦（`blocked_ad`），网络本身是通着的 —— 证明是内核规则拦下的。
- **网页自动弹窗**：打开演示页 2 秒后本应自动开新标签，服务器**没有收到** `/landing.html` 请求。

## 明确没做到的

- `meta` / JS 自动跳转：**没做成**。浏览器解析到 `meta refresh` 就内部排了跳转，事后删标签不取消。放弃。
- 托盘启动链路的端到端：未能复现（测试环境不允许启动窗口宿主）。建议使用者以日志为准验收。

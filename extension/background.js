// 2.0 · 反自动跳转 + 反弹窗标签页
// 思路：网页里主动开的标签、和「刚离开就落地到陌生站点」的跳转，一律回退/关掉。
// 真正的 JS 跳转（location.href=）浏览器不给拦，所以走「事后回退」。

const DEFAULTS = {
  blockPopups: true,
  blockJump: true,
  // 白名单：从这些站跳出去，才算「可疑跳转」。自己常逛的站可以往里加。
  allowHosts: [
    "github.com", "google.com", "baidu.com", "bilibili.com", "zhihu.com",
    "weibo.com", "qq.com", "taobao.com", "jd.com", "youtube.com", "bing.com",
    "wikipedia.org", "httpbin.org", "httpbingo.org"
  ],
  // 这些落地域名直接判为广告/跳转站，见到就回退
  blockHosts: []
};

async function conf() {
  const o = await chrome.storage.local.get(DEFAULTS);
  return Object.assign({}, DEFAULTS, o);
}

function hostOf(u) {
  try { return new URL(u).hostname.replace(/^www\./, ""); } catch { return ""; }
}

function allowed(host, list) {
  return list.some(function (a) { return host === a || host.endsWith("." + a); });
}

// tabId -> { url, ts }
const last = new Map();
let stats = { popups: 0, jumps: 0 };

async function bump(kind) {
  stats[kind]++;
  const total = stats.popups + stats.jumps;
  try {
    await chrome.action.setBadgeText({ text: total ? String(total) : "" });
    await chrome.action.setBadgeBackgroundColor({ color: "#e05656" });
    const log = (await chrome.storage.local.get({ log: [] })).log;
    log.unshift({ t: Date.now(), kind: kind });
    await chrome.storage.local.set({ stats: stats, log: log.slice(0, 200) });
  } catch (e) {}
}

// 从页面自己开的标签页：不是用户点的，就关
chrome.tabs.onCreated.addListener(async function (tab) {
  const c = await conf();
  if (!c.blockPopups) return;
  if (!tab.openerTabId) return;              // 不是页面开的，放过
  const opener = last.get(tab.openerTabId);
  if (!opener) return;
  const from = hostOf(opener.url);
  if (!allowed(from, c.allowHosts)) return;  // 不在白名单站点里，不管（避免误伤自己的业务）
  const to = hostOf(tab.pendingUrl || tab.url || "");
  if (!to) return;
  if (allowed(to, c.allowHosts) && c.blockHosts.length === 0) return;
  if (!allowed(to, c.allowHosts) || allowed(to, c.blockHosts)) {
    try { await chrome.tabs.remove(tab.id); await bump("popups"); } catch (e) {}
  }
});

// 提交导航：4 秒内从白名单站跳到陌生站，回退
chrome.webNavigation.onCommitted.addListener(async function (d) {
  if (d.frameId !== 0) return;
  const c = await conf();
  const now = hostOf(d.url);
  const prev = last.get(d.tabId);
  last.set(d.tabId, { url: d.url, ts: Date.now() });
  if (!c.blockJump || !prev) return;
  const from = hostOf(prev.url);
  const dt = Date.now() - prev.ts;
  if (dt > 4000) return;
  if (!allowed(from, c.allowHosts)) return;
  if (allowed(now, c.allowHosts) || from === now) return;
  // 命中：退回去，并标记一下避免死循环
  if (prev.jumping) return;
  try {
    await chrome.tabs.goBack(d.tabId);
    await bump("jumps");
  } catch (e) {}
});

chrome.runtime.onInstalled.addListener(function () {
  chrome.action.setBadgeText({ text: "" });
});

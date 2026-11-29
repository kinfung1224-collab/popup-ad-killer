// 3.2 · 反自动跳转：盯落地域名，立刻退回（不依赖内容脚本注入时机）
const api = (typeof browser !== "undefined" && browser.runtime) ? browser : chrome;

const DEFAULTS = {
  blockPopups: true,
  blockJump: true,
  windowMs: 6000,          // 跳转发生在这段时间内才算"自动跳"
  allowHosts: [            // 只有从这些站跳出去，才算可疑；自己常逛的往里加
    "github.com", "google.com", "baidu.com", "bilibili.com", "zhihu.com",
    "weibo.com", "qq.com", "taobao.com", "jd.com", "youtube.com", "bing.com",
    "wikipedia.org", "httpbin.org", "httpbingo.org", "127.0.0.1"
  ],
  blockHosts: []           // 见到就退，最狠
};

async function conf() {
  const o = await api.storage.local.get(DEFAULTS);
  return Object.assign({}, DEFAULTS, o);
}
function hostOf(u) { try { return new URL(u).hostname.replace(/^www\./, ""); } catch { return ""; } }
function known(h, list) { return list.some(function (a) { return h === a || h.endsWith("." + a); }); }

// MV3 的 service worker 会被挂起，内存状态留不住 → 用 storage.session 持久化
async function getState(id) {
  const k = "t" + id;
  const o = await api.storage.session.get(k);
  return o[k] || null;
}
async function setState(id, st) {
  const k = "t" + id;
  try { await api.storage.session.set({ [k]: st }); } catch (e) {}
}
let stats = { popups: 0, jumps: 0 };

async function bump(kind, extra) {
  stats[kind]++;
  const total = stats.popups + stats.jumps;
  try {
    await api.action.setBadgeText({ text: total ? String(total) : "" });
    await api.action.setBadgeBackgroundColor({ color: "#e05656" });
    const cur = await api.storage.local.get({ log: [] });
    cur.log.unshift({ t: Date.now(), kind: kind, info: extra || "" });
    await api.storage.local.set({ stats: stats, log: cur.log.slice(0, 200) });
  } catch (e) {}
}

// 页面自己开的新标签
api.tabs.onCreated.addListener(async function (tab) {
  const c = await conf();
  if (!c.blockPopups || !tab.openerTabId) return;
  const prev = await getState(tab.openerTabId);
  if (!prev) return;
  const from = hostOf(prev.url), to = hostOf(tab.pendingUrl || tab.url || "");
  if (!to) return;
  if (!known(from, c.allowHosts)) return;
  if (known(to, c.allowHosts) && !known(to, c.blockHosts)) return;
  try { await api.tabs.remove(tab.id); await bump("popups", from + " -> " + to); } catch (e) {}
});

api.webNavigation.onCommitted.addListener(async function (d) {
  if (d.frameId !== 0) return;
  const c = await conf();
  const now = Date.now();
  const prev = await getState(d.tabId);
  await setState(d.tabId, { url: d.url, ts: now, revertAt: (prev && prev.revertAt) || 0 });
  if (!c.blockJump || !prev) return;
  if (now - prev.ts > c.windowMs) return;

  const from = hostOf(prev.url), to = hostOf(d.url);
  if (!from || !to || from === to) return;
  if (!known(from, c.allowHosts)) return;
  if (known(to, c.allowHosts) && !known(to, c.blockHosts)) return;

  const recent = prev.revertAt || 0;
  if (now - recent < 4000) return;      // 防抖，避免来回跳
  await setState(d.tabId, { url: d.url, ts: now, revertAt: now });

  try { await api.tabs.goBack(d.tabId); await bump("jumps", from + " -> " + to); } catch (e) {}
});

api.runtime.onInstalled.addListener(function () { api.action.setBadgeText({ text: "" }); });

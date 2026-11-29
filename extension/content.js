// 3.1 · 页面内：掐掉 meta refresh，并把拦截脚本注入页面主世界
(function () {
  "use strict";

  // 1) 删掉 <meta http-equiv="refresh">，连同后来动态插进来的
  function killMeta(root) {
    if (!root.querySelectorAll) return;
    for (const m of root.querySelectorAll('meta[http-equiv]')) {
      if ((m.getAttribute("http-equiv") || "").toLowerCase() === "refresh") m.remove();
    }
  }
  killMeta(document);
  new MutationObserver(function (muts) {
    for (const m of muts) for (const n of m.addedNodes) {
      if (n.nodeType === 1) {
        if (n.tagName === "META") killMeta(n.parentNode || document);
        else killMeta(n);
      }
    }
  }).observe(document.documentElement, { childList: true, subtree: true });

  // 2) 注入主世界脚本（隔离世界改不到 window.open）
  try {
    const s = document.createElement("script");
    s.src = (typeof chrome !== "undefined" && chrome.runtime && chrome.runtime.getURL)
      ? chrome.runtime.getURL("inject.js")
      : "inject.js";
    s.async = false;
    (document.head || document.documentElement).appendChild(s);
    s.remove();
  } catch (e) {}
})();

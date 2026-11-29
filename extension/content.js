// 3.1.3 · 页面内：掐掉 meta refresh，并把拦截脚本注入页面主世界
(function () {
  "use strict";

  function killMeta(root) {
    if (!root || !root.querySelectorAll) return;
    for (const m of root.querySelectorAll('meta[http-equiv]')) {
      if ((m.getAttribute("http-equiv") || "").toLowerCase() === "refresh") m.remove();
    }
  }

  function boot() {
    const de = document.documentElement;
    if (!de) { return false; }
    killMeta(document);
    try {
      new MutationObserver(function (muts) {
        for (const m of muts) for (const n of m.addedNodes) {
          if (n.nodeType === 1) {
            if (n.tagName === "META") killMeta(n.parentNode || document);
            else killMeta(n);
          }
        }
      }).observe(de, { childList: true, subtree: true });
    } catch (e) {}
    return true;
  }

  // document_start 时 <html> 可能还没出现，轮询几次直到能挂上
  if (!boot()) {
    let n = 0;
    const t = setInterval(function () {
      if (boot() || ++n > 200) clearInterval(t);
    }, 0);
    document.addEventListener("DOMContentLoaded", function () { killMeta(document); });
  }

  // 注入主世界脚本
  try {
    const s = document.createElement("script");
    s.src = (typeof chrome !== "undefined" && chrome.runtime && chrome.runtime.getURL)
      ? chrome.runtime.getURL("inject.js")
      : "inject.js";
    s.async = false;
    s.onload = function () { try { s.remove(); } catch (e) {} };
    (document.head || document.documentElement).appendChild(s);
  } catch (e) {}
})();

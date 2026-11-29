// 2.0 · 页面内：掐掉 meta refresh、拦掉页面自己弹的窗
(function () {
  "use strict";

  // 1) 删掉 <meta http-equiv="refresh">，连同后来动态插进来的
  function killMeta(root) {
    if (!root.querySelectorAll) return;
    const list = root.querySelectorAll('meta[http-equiv]');
    for (const m of list) {
      const v = (m.getAttribute("http-equiv") || "").toLowerCase();
      if (v === "refresh") m.remove();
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

  // 2) window.open：没有真实点击就一律拒绝
  let gesture = 0;
  ["mousedown", "pointerdown", "keydown", "touchstart"].forEach(function (ev) {
    window.addEventListener(ev, function () { gesture = Date.now(); }, { capture: true, passive: true });
  });
  const realOpen = window.open;
  window.open = function () {
    const fresh = Date.now() - gesture < 1200;
    if (fresh) {
      try { return realOpen.apply(window, arguments); } catch (e) { return null; }
    }
    return null;
  };

  // 3) 自己跳自己（iframe 套娃式刷量）：顶层不能是空壳
  window.addEventListener("DOMContentLoaded", function () {
    if (window.top === window && !document.body) return;
  });
})();

// 3.1 · 在页面主世界（MAIN world）里做拦截
// 内容脚本跑在隔离世界，改不到页面的 window；必须注入到页面自己的上下文里。
(function () {
  "use strict";
  if (window.__pjkHooked) return;
  window.__pjkHooked = true;

  // 仅本机测试时回传一个记号，方便确认脚本真的注入了
  try {
    if (location.hostname === "127.0.0.1") new Image().src = "/__hook?p=" + encodeURIComponent(location.pathname);
  } catch (e) {}

  let gesture = 0;
  ["mousedown", "pointerdown", "keydown", "touchstart", "click"].forEach(function (ev) {
    window.addEventListener(ev, function () { gesture = Date.now(); }, { capture: true, passive: true });
  });

  const realOpen = window.open;
  window.open = function () {
    if (Date.now() - gesture < 1200) {
      try { return realOpen.apply(window, arguments); } catch (e) { return null; }
    }
    // 非点击触发：拒绝并留个痕迹，方便调试
    try { window.dispatchEvent(new CustomEvent("pjk-blocked-popup")); } catch (e) {}
    return null;
  };
})();

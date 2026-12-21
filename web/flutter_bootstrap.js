{{flutter_js}}
{{flutter_build_config}}

// main.dart.js and the asset files (the icon font above all) keep their names
// every build, and Cloudflare caches them for 4h — so a deploy would keep
// serving stale code and a stale icon subset. firebase.json predeploy swaps
// __BUILD__ for the deploy timestamp and copies assets/ under /b/<stamp>/, so
// every deploy loads from URLs no cache has seen. Unstamped (flutter run)
// nothing changes.
const build = "__BUILD__";
const stamped = build !== "__" + "BUILD__";
for (const b of _flutter.buildConfig.builds) {
  if (b.mainJsPath) b.mainJsPath += "?v=" + build;
}
const config = stamped ? { assetBase: "/b/" + build + "/" } : {};

// Hushlist and the home page on a phone or tablet: the canvas is drawn into #hl-app, in the page's own
// scroll, reaching past the window at both ends, so Safari's bars float over it and fold
// away as you scroll (see index.html's hl-mount rules, lib/products/hushlist/doc/).
// Everywhere else the canvas fills the window as ever. Only a fresh load can mount it,
// so the app reloads when you open Hushlist from another page (HLDocPage).
const hushlist =
  (location.pathname.startsWith("/hushlist") || location.pathname === "/" || location.pathname === "/about") &&
  matchMedia("(pointer: coarse)").matches;
if (hushlist) {
  const host = document.createElement("div");
  host.id = "hl-app";
  document.body.append(host);
  _flutter.loader.load({
    onEntrypointLoaded: async (engineInitializer) => {
      const runner = await engineInitializer.initializeEngine({
        ...config,
        hostElement: host,
      });
      await runner.runApp();
    },
  });
} else {
  _flutter.loader.load(stamped ? { config } : {});
}

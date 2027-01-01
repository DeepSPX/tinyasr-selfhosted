// Cross-origin isolation for a static host (GitHub Pages can't set headers): every response this page and its workers
// get comes back with COOP / COEP, so SharedArrayBuffer and WebAssembly threads work (index.html registers it).
// Also the PWA's service worker: a versioned cache-first layer keeps the page usable offline (install / reload-safe).
const CACHE = "tinyasr-v1.2.0";
const SHELL = ["./", "./index.html", "./manifest.webmanifest", "./favicon.ico",
  "./icons/favicon-48.ico", "./icons/icon-192.png", "./icons/icon-512.png", "./icons/apple-touch-icon.png"];
self.addEventListener("install", ev => ev.waitUntil(
  caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())));
self.addEventListener("activate", ev => ev.waitUntil(
  caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith("tinyasr-") && k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim())));
self.addEventListener("fetch", ev => {
  const r = ev.request;
  if (r.cache === "only-if-cached" && r.mode !== "same-origin") return;
  ev.respondWith((async () => {
    if (r.method === "GET" && new URL(r.url).origin === self.location.origin) {
      const hit = await caches.match(r, { ignoreSearch: true });
      if (hit) return withHeaders(hit);
      const res = await fetch(r);
      if (res.ok || res.status === 0) { try { await caches.open(CACHE).then(c => c.put(r, res.clone())); } catch {} }
      return withHeaders(res);
    }
    return withHeaders(await fetch(r));
  })());
});
const withHeaders = res => {
  const h = new Headers(res.headers);
  h.set("Cross-Origin-Opener-Policy", "same-origin");
  h.set("Cross-Origin-Embedder-Policy", "require-corp");
  h.set("Cross-Origin-Resource-Policy", "cross-origin");
  return new Response(res.body, { status: res.status, statusText: res.statusText, headers: h });
};

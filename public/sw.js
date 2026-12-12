const CACHE_PREFIX = "cse-iulia-hasdeu-";
const CACHE_VERSION = "v2";
const SHELL_CACHE = CACHE_PREFIX + "shell-" + CACHE_VERSION;
const ASSET_CACHE = CACHE_PREFIX + "assets-" + CACHE_VERSION;
const SHELL = ["/", "/manifest.webmanifest", "/icon.svg"];

self.addEventListener("install", event => {
  event.waitUntil(caches.open(SHELL_CACHE).then(cache => cache.addAll(SHELL)));
  self.skipWaiting();
});

self.addEventListener("activate", event => {
  event.waitUntil(
    caches.keys().then(keys => Promise.all(
      keys.filter(key => key.startsWith(CACHE_PREFIX) && key !== SHELL_CACHE && key !== ASSET_CACHE)
        .map(key => caches.delete(key))
    )).then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", event => {
  const request = event.request;
  if (request.method !== "GET") return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  // Never cache authentication, API, private documents, or user-generated data.
  if (/\/auth\/|\/rest\/v1\/|\/storage\/|\/functions\/|\/api\/|\/private\//i.test(url.pathname)) return;

  if (request.mode === "navigate") {
    event.respondWith(
      fetch(request).then(response => {
        if (response.ok) caches.open(SHELL_CACHE).then(cache => cache.put("/", response.clone()));
        return response;
      }).catch(() => caches.match("/") )
    );
    return;
  }

  const isStatic = request.destination === "script" || request.destination === "style" ||
    request.destination === "font" || request.destination === "image" ||
    url.pathname.startsWith("/assets/") || url.pathname === "/manifest.webmanifest" || url.pathname === "/icon.svg";
  if (!isStatic) return;

  event.respondWith(
    caches.open(ASSET_CACHE).then(async cache => {
      const cached = await cache.match(request);
      if (cached) return cached;
      const response = await fetch(request);
      if (response.ok && response.type === "basic") await cache.put(request, response.clone());
      return response;
    })
  );
});

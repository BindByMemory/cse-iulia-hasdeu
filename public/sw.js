const CACHE_PREFIX = "cse-iulia-hasdeu-";
const CACHE_VERSION = "v5";
const SHELL_CACHE = CACHE_PREFIX + "shell-" + CACHE_VERSION;
const ASSET_CACHE = CACHE_PREFIX + "assets-" + CACHE_VERSION;
const SHELL = ["/", "/manifest.webmanifest", "/butterfly-icon.svg?v=3"];

self.addEventListener("install", event => {
  event.waitUntil((async () => {
    const shell = await caches.open(SHELL_CACHE);
    await shell.addAll(SHELL);

    // Pre-cache the current Vite entry bundles during install. This means the
    // first installed offline session does not depend on a second online visit.
    const appShell = await shell.match("/");
    if (appShell) {
      const html = await appShell.clone().text();
      const assetPaths = Array.from(html.matchAll(/(?:src|href)=["']([^"']+)["']/g))
        .map(match => match[1])
        .filter(path => path.startsWith("/assets/"));
      const uniquePaths = [...new Set(assetPaths)];
      const assets = await caches.open(ASSET_CACHE);
      await Promise.allSettled(uniquePaths.map(async path => {
        const response = await fetch(path, { cache: "reload" });
        if (response.ok && response.type === "basic") {
          await assets.put(path, response);
        }
      }));
    }
  })());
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
        if (response.ok) {
          caches.open(SHELL_CACHE).then(cache => cache.put("/", response.clone()));
        }
        return response;
      }).catch(async () => {
        const cached = await caches.match("/");
        return cached || new Response("Ești offline. Deschide aplicația după ce revii online pentru a reîncărca datele.", {
          status: 503,
          headers: { "Content-Type": "text/plain; charset=utf-8" }
        });
      })
    );
    return;
  }

  const isStatic = request.destination === "script" || request.destination === "style" ||
    request.destination === "font" || request.destination === "image" ||
    url.pathname.startsWith("/assets/") ||
    url.pathname === "/manifest.webmanifest" ||
    url.pathname === "/icon.svg" ||
    url.pathname === "/butterfly-icon.svg";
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

self.addEventListener("push", event => {
  let payload = {};
  try {
    payload = event.data ? event.data.json() : {};
  } catch {
    payload = { body: event.data ? event.data.text() : "" };
  }
  const title = typeof payload.title === "string" && payload.title.trim()
    ? payload.title.slice(0, 120)
    : "CȘE Hub";
  const body = typeof payload.body === "string" ? payload.body.slice(0, 220) : "Ai o notificare nouă.";
  event.waitUntil(self.registration.showNotification(title, {
    body,
    icon: "/butterfly-icon.svg?v=3",
    badge: "/butterfly-icon.svg?v=3",
    tag: typeof payload.tag === "string" ? payload.tag.slice(0, 120) : undefined,
    data: { url: "/?notifications=1" },
    renotify: false
  }));
});

self.addEventListener("notificationclick", event => {
  event.notification.close();
  event.waitUntil((async () => {
    const targetUrl = new URL(event.notification.data?.url || "/?notifications=1", self.location.origin).href;
    const windows = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
    for (const client of windows) {
      if ("focus" in client) {
        if ("navigate" in client) await client.navigate(targetUrl);
        return client.focus();
      }
    }
    return self.clients.openWindow(targetUrl);
  })());
});


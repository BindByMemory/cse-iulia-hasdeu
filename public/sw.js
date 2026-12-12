const CACHE = "cse-shell-v1";
const SHELL = ["/", "/manifest.webmanifest"];
self.addEventListener("install", event => event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(SHELL))));
self.addEventListener("activate", event => event.waitUntil(self.clients.claim()));
self.addEventListener("fetch", event => {
  const request = event.request;
  if (request.method !== "GET" || new URL(request.url).origin !== self.location.origin) return;
  // Do not cache API responses, user profiles, credentials, reports, or documents.
  if (request.url.includes("/api/") || request.url.includes("/private/")) return;
  event.respondWith(caches.match(request).then(cached => cached || fetch(request)));
});
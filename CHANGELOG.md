# Changelog

All notable changes to the CȘE · Iulia Hașdeu app are recorded here.

## 2026-12-20 — PWA and mobile interaction polish

- Bumped the service-worker cache namespace to v4 so installed clients receive the updated shell.
- Replaced the obsolete precached icon path with the butterfly app icon used by the current manifest.
- Pre-cached the Vite entry JavaScript and CSS assets during service-worker installation, improving first-install offline resilience.
- Preserved the rule that authentication, Supabase API, storage, and private routes are never cached.
- Added safe-area spacing for fixed bottom navigation and increased touch targets on coarse-pointer devices.
- Suppressed hover-only sticky states on touchscreens while retaining desktop hover treatments.
- No database schema, authentication, member-role, QR, or RLS behavior was changed.

## 2026-12-20 — Keyboard focus for search

- Added a visible focus-within treatment to the member search field, whose inner input intentionally resets its own outline.
- Reuses the existing wine accent and focus-ring palette; no layout, search behavior, roles, or data access changed.
- Reversible by removing the `.searchbox:focus-within` rule.

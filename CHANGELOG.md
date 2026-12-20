# Changelog

All notable changes to the CȘE · Iulia Hașdeu app are recorded here.

## 2026-12-20 — Keyboard skip navigation

- Added a keyboard-only “Sari la conținut” link before the repeated application header and navigation.
- Added a visible wine-and-cream focus treatment and a focus target on the main content landmark.
- Kept the link out of the visual layout until keyboard focus reaches it; reduced-motion preferences are respected.
- No role, authentication, attendance, QR, Supabase, private-profile, service-worker, or butterfly-asset behavior was changed.

## 2026-12-20 — Public member profiles

- Replaced the private-profile concept with member profiles visible to every authenticated CȘE Hub user.
- Removed per-role visibility switches; members continue to edit only their own profile details.
- Renamed the profile table to `member_profiles`, removed obsolete visibility flags, and updated RLS to allow reads by authenticated users while keeping writes owner-only.
- Kept anonymous access disabled; profile details are not exposed to logged-out visitors or the public internet.


## 2026-12-20 — PWA and mobile interaction polish

- Bumped the service-worker cache namespace to v4 so installed clients receive the updated shell.
- Replaced the obsolete precached icon path with the butterfly app icon used by the current manifest.
- Pre-cached the Vite entry JavaScript and CSS assets during service-worker installation, improving first-install offline resilience.
- Preserved the rule that authentication, Supabase API, storage, and private routes are never cached.
- Added safe-area spacing for fixed bottom navigation and increased touch targets on coarse-pointer devices.
- Suppressed hover-only sticky states on touchscreens while retaining desktop hover treatments.
- No database schema, authentication, member-role, QR, or RLS behavior was changed.

## 2026-12-20 — BEx title and private member profiles

- Changed the BEx role label from the generic executive/member wording to “BEx CȘE” in the profile badge and role labels.
- Added a private member-profile table for biography, avatar URL, contact email, Instagram and LinkedIn links.
- Added database-enforced row-level policies: owners can manage their own details; active BEx members and department directors can view only profiles whose corresponding visibility option is enabled. Both visibility options default to false.
- Added profile editing, URL/email validation, and separate visibility controls in the Profile page.
- The member directory displays private details only when Supabase RLS returns them to an authorized viewer.
- Basic roster data, account roles, QR issuance/verification, attendance workflows and existing profile records were not modified.
- Reversal: remove the private-profile UI and directory join, then drop the private profile table and its policies; restore the previous generic BEx label.
- Build follow-up: aligned the member-directory relationship type with Supabase's array-shaped PostgREST relation response.

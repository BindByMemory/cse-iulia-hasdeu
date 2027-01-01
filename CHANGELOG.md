# Changelog

All notable changes to the CȘE · Iulia Hașdeu app are recorded here.

## 2027-01-01 — Prevent duplicate notification delivery retries

- Disable the announcement retry control while its authenticated dispatch request is in flight and show an explicit progress label.
- Guard the retry handler against a second invocation for the same announcement and restore the control after success or failure.
- Preserve the existing BEx authorization, delivery jobs, retry semantics, role targeting, RLS, service worker, and notification content. Reversible UI-only change; no database or secret changes.

## 2026-12-31 — Actionable notification delivery feedback

- Show push and email delivery counts after an announcement dispatch or manual retry, including skipped and failed deliveries.
- When the authenticated dispatch function reports missing configuration, surface the exact required Supabase secret names without exposing secret values.
- Keep announcement publication, recipient selection, authentication, RLS, delivery-job state, and service-worker behavior unchanged.
- Reversible UI-only change; no database migration or secret modification.

## 2026-12-29 — Announcement notifications and inbox

- Add an in-app notification centre with unread counts, read state, and live updates for the signed-in member.
- Add BEx-only audience selection and per-announcement push/email controls; email is off by default. Existing announcements are not retroactively delivered.
- Persist the audience and selected channels at publication time; edits do not resend or alter delivery settings.
- Add RLS-protected notification and push-subscription tables, recipient-scoped announcement visibility, and server-side delivery jobs.
- Extend the existing Service Worker with Web Push handling while preserving the rule that auth, Supabase API, storage, private routes, and personal data are never cached.
- The additive notification schema and RLS policies are applied to the production Supabase project; rollback-only audience and delivery-job tests passed.
- The authenticated Edge Function is deployed. Push delivery awaits the private VAPID secret; email delivery awaits Resend credentials and a verified sender. No private credentials are committed.

## 2026-12-29 — Remove duplicate keyboard-focus selector

- Remove a repeated `button:focus-visible` selector from the shared non-form focus rule; keep the same outline, offset, and coverage for buttons, links, button roles, and disclosure summaries.
- Preserve the separate input, textarea, and select focus treatment.
- CSS-only cleanup; no visual, functional, role, authentication, attendance, QR, database, RLS, privacy, service-worker, or butterfly-artwork changes.

## 2026-12-28 — Restore visible keyboard focus on links and buttons

- Add a consistent wine-rose focus outline to buttons, links, elements with `role="button"`, and disclosure summaries when reached by keyboard.
- Preserve the existing more specific focus treatments for account-menu items, member social links, and the skip link.
- CSS-only accessibility improvement; no changes to application actions, roles, authentication, attendance, QR signing, Supabase, RLS, private-profile visibility, service-worker caching, or butterfly artwork.

## 2026-12-26 — Respect system reduced-motion preferences

- Add a global `prefers-reduced-motion: reduce` safeguard that disables non-essential CSS keyframe animations and spatial transitions throughout the app, and turns off smooth scrolling for users who request reduced motion.
- Preserve immediate functional state changes and subtle colour, background, border, and shadow feedback.
- CSS-only accessibility improvement; no changes to roles, authentication, attendance, QR signing, Supabase, RLS, private data, service-worker caching, or butterfly artwork.

## 2026-12-25 — Increase header icon-button touch targets

- Increase the shared header icon buttons from 39 × 39 px to 44 × 44 px, including explicit minimum dimensions, for more comfortable pointer and touch use.
- Preserve the existing circular shape, icon size, wine/cream styling, labels, and button actions.
- CSS-only change; no routes, roles, authentication, attendance, QR, database, RLS, PWA caching, or butterfly artwork changes.

## 2026-12-25 — Icon-only contact links in Members directory

- Replace visible blue Instagram, e-mail, and LinkedIn text links in member rows with compact icon-only links.
- Reuse the profile's existing mail, Instagram, and LinkedIn icon treatments; preserve each destination and leave the individual member profile unchanged.
- Stop icon-link clicks from bubbling to the clickable member row.

## 2026-12-25 — Remove biography from the Members directory

- Remove the member-written biography from each row in the Members directory to keep the roster compact and readable.
- Preserve member biographies in the individual member profile and keep contact links and profile editing unchanged.

## 2026-12-25 — Collapsible member information and social icons

- Make the member profile information section collapsible with a clear disclosure chevron.
- Replace text-only contact links with compact, accessible icon links for email, Instagram, and LinkedIn; Instagram and LinkedIn marks are inline SVG vectors.
- Preserve the existing profile data, destinations, and visibility rules.

## 2026-12-25 — Fix profile contact email validation

- Correct the email validation regular expression in the profile form so normal addresses such as `nacuyannisgabriel@gmail.com` are accepted.
- Keep trimming surrounding whitespace and reject malformed addresses.

## 2026-12-24 — Fix member creation class lookup permissions

- Add a narrowly scoped `SELECT` grant on `public.classes` for `service_role`, used by the `create-member` Edge Function to validate a class before inviting a member.
- No privileges are added for `anon` or `authenticated`; existing RLS policies and BEx authorization remain unchanged.

## 2026-12-24 — Member creation class diagnostics

- Separate a genuine missing-class result from a database/API query failure in `create-member`.
- Return the underlying query error for diagnosis instead of incorrectly reporting every failure as a missing class.
- No invitation, profile, role, or authorization behavior changed.

## 2026-12-24 — Fix QR verifier column ambiguity

- Qualify `profiles.full_name` and `profiles.active` in the secure QR verifier to avoid collision with its `RETURNS TABLE` output variables.
- Preserve BEx authorization, six consecutive signed codes, freshness checks, HMAC verification, and replay protection.

## 2026-12-24 — QR verification diagnostics

- Show the actual, non-empty Supabase RPC error message when six QR codes are rejected, instead of replacing every server-side failure with the same expired/invalid message.
- Keep the existing six-code consecutive-window checks, BEx-only authorization, HMAC signature validation, replay protection, and token expiry rules unchanged. No database function, RLS policy, migration, or QR signing behavior changed.

## 2026-12-24 — Expose account-creation error details

- Updated the BEx member-creation form to read the JSON error response from Supabase `create-member` Edge Function HTTP errors, instead of displaying only the generic `Edge Function returned a non-2xx status code` message.
- Preserved the existing Edge Function, role validation, invitation flow, authentication, and database policies. No backend secrets, RLS policies, migrations, or account records were changed.

## 2026-12-24 — Member profile actions and avatar rendering

- Removed the always-visible BEx account deletion button from the Council structure list; moved the same role- and member-type-gated action into the opened member profile, retaining password confirmation and the existing server-side delete function.
- Normalized the embedded `member_profiles` relation through a small accessor that safely handles the one-to-one object returned by PostgREST and the array shape inferred by the existing Supabase TypeScript client. The live schema confirms `member_profiles.user_id` is the primary-key foreign key to `profiles.id`; indexing the relation as `[0]` hid uploaded avatars and profile details at runtime.
- Verified live RLS for `member_profiles` remains authenticated-read and owner-write; no policies, migrations, role gates, authentication, attendance, QR, service worker, private-profile table or butterfly artwork were changed.

## 2026-12-23 — Keyboard navigation for the account menu

- Added menu semantics and keyboard focus management: opening moves focus to the first item; Arrow Up/Down wrap through items; Home/End move to the first/last item; Escape closes and restores focus to the trigger.
- Removed the decorative dismiss layer from sequential keyboard navigation while preserving pointer dismissal.
- Kept the existing account actions, role-gated QR entry, authentication, attendance, Supabase, RLS, service worker, private-profile data and butterfly artwork unchanged.

## 2026-12-22 — Keyboard dismissal for the account menu

- Added Escape-key dismissal while the account menu is open and returned keyboard focus to its trigger.
- Added a stable trigger/panel relationship and an accurate open/close accessible name while preserving the existing disclosure-style interaction and visual design.
- No role checks, navigation destinations, sign-out behavior, authentication, QR, attendance, database, RLS, service-worker, or butterfly artwork changes.

## 2026-12-21 — Restore account dropdown styling

- Restored the missing account-menu layout, spacing, typography, borders, shadow, and wine/cream hover and focus states.
- Added compact mobile sizing, dark-theme colours, reduced-motion handling, and a dismiss layer without changing menu items, role checks, navigation, or sign-out behavior.
- CSS-only repair; no authentication, QR, attendance, database, RLS, service-worker, or butterfly artwork changes.

## 2026-12-21 — Screen-reader announcements for app feedback

- Marked existing error messages as atomic alert regions and success/status messages as atomic polite status regions, including sign-in, password setup, QR verification and the authenticated app shell.
- Preserved the existing visual notices, dismissal controls, authentication, QR signing and verification behavior; no database, RLS, private-profile, service-worker or artwork changes.
- Based on W3C WCAG 2.2 Technique ARIA19 for errors and ARIA22 for status messages.

## 2026-12-20 — Keyboard skip navigation

- Added a keyboard-only “Sari la conținut” link before the repeated application header and navigation.
- Added a visible wine-and-cream focus treatment and a focus target on the main content landmark.
- Kept the link out of the visual layout until keyboard focus reaches it; reduced-motion preferences are respected.
- No role, authentication, attendance, QR, Supabase, private-profile, service-worker, or butterfly-asset behavior was changed.

## 2026-12-20 — Restore original typography and homepage identity

- Restored the original DM Sans body font and Playfair Display heading font, removing the Poppins + Nunito trial overrides.
- Replaced the homepage supporting line with the requested school-wide student-representation description.
- Restored the homepage student-reach metric as 1,059 students, based on the published 2025–2026 enrollment figure for CNIH.


## 2026-12-20 — Member detail pages and AG participation history

- Made each entry in the Council structure open a dedicated member profile with their profile photo, role, class/department, bio and contact links.
- Added a manually maintained AG participation history per member. BEx can add and remove dated entries with optional notes; records are explicitly labelled manual and are not inferred from QR confirmations.
- Added a database table with RLS: authenticated active members can read the records; only BEx can insert, update or delete them.
- Cropped profile photos to a centered 1:1 square without shrinking the source image, fixed profile-name typography with responsive Poppins sizing, and added a remove-photo control.
- Standardized user-facing role labels to “BEx”.

## 2026-12-20 — Account menu, compact identity header and avatar uploads

- Moved certificates, feedback, confidential alerts and the BEx QR verifier into a top-right account dropdown alongside sign-out.
- Kept the five primary destinations in the bottom navigation and removed the extra strip beneath it.
- Prevented long account names and role labels from wrapping awkwardly in the mobile header; added safe truncation and profile-name wrapping behavior.
- Added direct PNG, JPG/JPEG and WebP profile-photo uploads to a dedicated public avatar bucket, limited to 5 MB; authenticated users can read avatars while each account can upload only into its own storage folder.

## 2026-12-20 — Poppins + Nunito typography trial

- Added Poppins for headings, key labels, navigation, and bold UI emphasis.
- Added Nunito for body copy, form fields, and longer reading text.
- Kept the existing wine/cream palette, layout, spacing, and butterfly artwork unchanged so the typography can be evaluated independently.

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

## 2026-12-27 — Restore visible keyboard focus on form controls

- Restore a clear 3px wine-rose focus outline for keyboard-focused inputs, textareas and selects after the general focused-field styling.
- Preserve the existing pointer/focus appearance, wine/cream palette and form behavior.
- No authentication, role, attendance, QR, service-worker, database or RLS behavior changed.
- Reversal: remove the final `:focus-visible` form-control rule from `src/styles.css`.

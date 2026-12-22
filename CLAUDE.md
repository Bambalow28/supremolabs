# CLAUDE.md

Flutter **web** app. The parent business site — `supremolabs.com` — hosting
every other project under a path: `/famfi`, `/travelsync`, `/plansync`,
etc. Not a twin of any single app; it's the umbrella all of them sit under.

Layout: Dart, `pubspec.yaml`, `lib/`, `test/`.

## Builds / CI

See parent CLAUDE.md — default repo/branch apply. No self-hosted runner yet;
add one only once this ships to prod like the other four.

## Backend / hosting

Firebase Hosting, project ID `supremolabs` (console:
https://console.firebase.google.com/project/supremolabs/overview). Deploy:
`firebase deploy --only hosting --project supremolabs` (its predeploy builds
with `--no-tree-shake-icons` and runs `tool/stamp_build.sh`, which stamps the
build and mirrors `assets/` under `/b/<stamp>/` so Cloudflare's 4h cache can't
serve a stale icon font or `main.dart.js`; put `flutter` on PATH first).
Firebase and Supabase start in the background (`lib/app/backends.dart`); pages
that need one are wrapped in `BackendGate`.
SPA rewrite (`**` → `/index.html`) is in `firebase.json`. Per-product routing:
each product (`/travelsync`, `/famfi`, etc.) is its own dedicated page
within this app, styled to match that product's own site/branding (e.g.
`/travelsync` mirrors travelsync_website's look) — not a deep-link redirect
out. Custom domain `supremolabs.com` is connected via Firebase Hosting (DNS
verified, cert provisioning).

## Events (/events)

Not Flutter: one static page, `web/events/index.html` (invitations + RSVP),
served ahead of the SPA rewrite. Data is `iv_events/{id}` and its `guests`
in this project's Firestore; rules are the Events block in `firestore.rules`
(`events/*` there is Hushlist's). Deploy rules with
`firebase deploy --only firestore:rules`. Keep scripts inline (Cloudflare
caches `.js` for 4h). `mockups/events/` is the old localStorage mockup.

## Design

Dark, Bond-film world (`lib/home/bond.dart`). The home page opens on the
study (`lib/home/study.dart`): a man stroking a cat behind a desk, drawn as
HTML/SVG markup in a platform view (`study_markup.dart`, from
`mockups/study/index.html`), with every app a case file fanned on the desk
that opens a dossier. Below it, the Lineup film reel (`lib/home/lineup.dart`).
Shaped via `/impeccable`; see
`DESIGN.md`.

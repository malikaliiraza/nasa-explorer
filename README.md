# NASA Explorer
Live demo: https://nasaexplorer-pk.web.app

A Flutter app built with NASA Open APIs — daily space picture, Mars rover photos and asteroid tracker.

## Features

- **Astronomy Picture of the Day (APOD)** — today's picture with real title and explanation, plus a date picker to browse past pictures (archive from 16 June 1995). Video entries show a thumbnail and a "Watch video" button instead of a broken image. Reads NASA's current apod-basic endpoint (see "Known API issues" below).
- **Mars Rover Photos** — Curiosity & Perseverance photos by Earth date or Sol, with camera filter, 2-column grid and a full-screen detail view (camera, Sol, Earth date, rover name/status). The rover manifest drives the defaults: the date picker opens on the manifest's newest photo date.
- **Asteroids (NEO)** — Near Earth Objects for a date range of at most 7 days (NASA's feed limit, enforced in the UI and the repository), grouped by close-approach date with size, miss distance, speed and a red/green hazard badge, plus a detail view with full close-approach data and a JPL database link.
- **Saved** — favourite APOD entries and Mars photos saved on the device with SharedPreferences (heart button on the APOD page and on the Mars photo detail page). The Saved tab lists them newest first, re-opens them from the saved payload with no network call, and removes them with the delete button.

## Tech

Flutter 3.47.5, Dart 3.13.4, Clean Architecture (feature-first), NASA APIs (`science.nasa.gov` for APOD, `api.nasa.gov` for Mars), `cached_network_image`, `shared_preferences`.

## How to run

1. Get a free API key from https://api.nasa.gov (no credit card needed; the public `DEMO_KEY` also works for testing, 30 requests/hour). The key is only needed for Mars — APOD's new endpoint needs no key.
2. `flutter pub get`
3. Run with your key (never commit a key to the repo):
   ```bash
   flutter run --dart-define=NASA_API_KEY=YOUR_KEY
   ```
   Without `--dart-define` the app falls back to `DEMO_KEY`.
4. Web build:
   ```bash
   flutter build web --release
   ```

## Project structure

```
lib/
  main.dart
  app.dart                  # MaterialApp + bottom navigation (4 tabs)
  core/
    config/app_config.dart  # API key via String.fromEnvironment, APOD + Mars URIs
    network/                # ApiClient (15s timeout, error mapping, JSON list support)
    theme/                  # Dark space theme
    utils/html_text.dart    # HTML-to-plain-text for NASA WordPress fields
    widgets/                # Loading / error / image / coming-soon views
  features/
    apod/                   # Entity, model, repository, APOD page + card
    mars/                   # Entity, models, repository, Mars page + card + detail
    neo/                    # Entity, model, repository, NEO page + card + detail
    saved/                  # SavedItem entity, SharedPreferences repository,
                            # Saved page + APOD detail + heart button
test/
  apod_model_test.dart      # Legacy + apod-basic parsing, placeholder detection
  apod_page_test.dart       # Loading, video button, error + retry, placeholder notice
  app_config_test.dart      # Date formatting, APOD + Mars + NEO URIs, DEMO_KEY default, 7-day rule
  api_client_test.dart      # 200 / NASA 500 / 429 / HTML 404 error mapping, JSON lists
  html_text_test.dart       # Tag stripping, entity decoding
  mars_model_test.dart      # Photo + manifest parsing
  mars_repository_test.dart # 200 / empty / 404 service-unavailable mapping
  mars_page_test.dart       # Grid, empty state, errors + retry, rover switch, Sol mode, detail
  neo_model_test.dart       # Feed parsing, string numbers, hazardous flag, diameter labels
  neo_repository_test.dart  # 200 + sorting, empty feed, 7-day rejection, NASA 400
  neo_page_test.dart        # Grouped list + badges, empty state, error + retry, range validation, detail
  saved_repository_test.dart # Save / load / remove, no duplicates, persistence, corrupt data
  saved_page_test.dart      # Empty state, list, delete, APOD + Mars detail navigation
  save_button_test.dart     # Heart toggle save/remove with persistence
```

## Screenshots

No screenshots are committed yet — capturing them hit two environment
limits on 2026-11-26 (Day 5), both documented here so the next attempt
starts from the facts:

1. **Headless browser (tried first):** the Chromium in this VM refuses
   to load local-network pages — `ERR_BLOCKED_BY_LOCAL_NETWORK_ACCESS_CHECKS`
   for `127.0.0.1` and `localhost`, even with
   `--disable-features=LocalNetworkAccessChecks` and even when launched
   directly on the app URL. So no headless-browser screenshot of the
   web build is possible in this VM. The user can take them on his PC
   with the running app (APOD, Mars, Asteroids, Saved).
2. **Flutter golden renders (tried second):**
   `test/screenshot_goldens_test.dart` renders each tab at 1280x900
   with the real repositories and live NASA data (tagged `screenshot`,
   excluded from the default suite — see below). The first capture run
   produced only loading-state frames: the test run's approval timed
   out before it could finish, and the run also exposed a harness gap
   (the `path_provider` mock missed `getApplicationSupportDirectory`,
   now fixed). The loading-state frames were deleted, not kept — they
   would misrepresent the app. Re-run the capture after approval with:
   ```bash
   flutter test --tags screenshot --update-goldens test/screenshot_goldens_test.dart
   flutter test --tags screenshot   # verify the goldens
   ```
   Goldens land in `test/goldens/`; copy the verified ones to
   `screenshots/` and embed them here.

## Known API issues (verified 2026-11-26, all by live probing)

### 1. APOD moved — legacy endpoint returns a placeholder (FIXED)

NASA moved APOD from apod.nasa.gov to science.nasa.gov at the end of
September 2026. Since then the legacy `api.nasa.gov/planetary/apod`
still answers HTTP 200, but returns the title "NASA Science" and the
NASA logo as `url`/`hdurl` for **every** date — the explanation text is
still the real one. The legacy endpoint is retired on 1 December 2026.

**Fix:** the app now reads NASA's current endpoint
`https://science.nasa.gov/wp-json/wp/v2/apod-basic` (no API key needed,
CORS allows browser calls). Verified live: 2026-11-26 returns the real
title "Eye in the Sky: The Milky Way over Lençóis" with the real image
(`assets.science.nasa.gov/.../Milky_Way_Lencois.jpg`), and 2024-01-01
returns "NGC 1232: A Grand Design Spiral Galaxy". Dates use a `yymmdd`
range (`?date_from=261126&date_to=261126`); a future or pre-archive
date returns an empty list, which the app reports as "No picture for
this date". HTML fields (explanation, credit) are cleaned to plain
text, the leading "Explanation:" label and the trailing "Tomorrow's
picture:" note are dropped, and video entries open the article page
with the `hdurl` poster frame.

The NASA Image and Video Library API (`images-api.nasa.gov`) was also
tested as an alternative source: it returns 0 hits for `apod` and for
the 2026-11-26 picture, so it cannot supply APOD images and is not
used. As a safety net the app still detects a placeholder payload
(title "NASA Science" + logo URL) and shows an amber notice instead
of presenting the logo as the picture.

### 2. Mars Photos API is down at NASA's side (feature built, honestly degraded)

Every Mars Photos endpoint — manifests and photos, all four rovers
(Curiosity, Perseverance, Opportunity, Spirit), by Sol and by Earth
date — returns **HTTP 404 with a Heroku "No such app" HTML page**.
Probed 2026-11-26: manifests for all 4 rovers, photos for
Curiosity Sol 1000 / Earth date 2026-11-20, Perseverance Sol 100 /
Earth date 2021-03-01 — all identical 404 HTML, no rate-limit headers.
This is **not** a DEMO_KEY problem and not an app bug: independent
sources (NASA MCP Server docs) confirm the upstream has returned
HTTP 404 "No such app" since at least 2026-09-29.

**What the app does:** the Mars feature is fully built (rover
dropdown, Earth date / Sol, camera filter, grid, detail view) and
fully tested with fakes, but until NASA restores the service the Mars
tab shows the honest error: "Mars Photos service is currently
unavailable — NASA returned 404 for this request. Please try again
later." with a Retry button. There is no known-good date right now;
when the service recovers, the page defaults to the manifest's
`max_date` automatically. **Re-probed on Day 5 (2026-11-26 evening):
still HTTP 404 "No such app"** for both manifests and for Curiosity
Sol 1000 / Perseverance Sol 100 photos — the outage is unchanged.
Opportunity / Spirit are not listed: their
manifests are unreachable too, and they finished their missions years
ago. The NASA Image Library was tested as an alternative — it returns
general library photos (e.g. wheel mock-ups, pre-launch photos), not
rover photos by Sol/date, so it is not used as a substitute and no
photo is ever fabricated.

### 3. NEO feed works — and enforces its 7-day limit (verified 2026-11-26)

Unlike Mars Photos, the NeoWs feed is healthy: `neo/rest/v1/feed` for
2026-11-26..2026-12-03 returns **HTTP 200 with 47 objects, 6 of them
potentially hazardous**; a 1-day range returns 11 objects, and
`neo/rest/v1/neo/browse` also returns HTTP 200. An 8-day range returns
**HTTP 400 "The Feed date limit is only 7 Days"**, so the app enforces
the limit before calling: the end-date picker never offers a date more
than 7 days after the start, and the repository rejects longer ranges
without touching the network.

## Status

Day 1–5 complete except README screenshots (pending — see above):
scaffold, dark theme, bottom navigation, APOD on the new endpoint
with real pictures, Mars Rover feature end-to-end (against the real
API, currently down — see above; Day 5 re-probe confirms the outage
is unchanged, and the Day 4 latent stale-error pattern in MarsPage's
photo loading is now fixed the same way as the NEO page, with a
regression test), Asteroids (NEO feed, live and working) and Saved
favourites persisted on the device.
`flutter analyze` 0 issues, **77/77 tests pass** in the default suite
(`flutter test --exclude-tags screenshot`; the 4 live-data screenshot
goldens in `test/screenshot_goldens_test.dart` are tagged `screenshot`
and run separately because they hit live APIs), `flutter build web
--release` succeeds (41 MB). Local git history is ready (4 commits:
scaffold+APOD, Mars, NEO+Saved, Day 5 hardening); no remote is
configured yet — create the `malikaliiraza/nasa-explorer` repo on
GitHub and push.

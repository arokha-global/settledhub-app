# SettledHub: mobile app (Flutter)

Android and iOS app for [settledhub.com](https://settledhub.com), migrated from
[`frontend-settledhub`](https://github.com/arokha-global/frontend-settledhub) (Next.js).
It talks to the same NestJS API ([`backend-settledhub`](https://github.com/arokha-global/backend-settledhub)).
It uses the same stack and folder layout as
[`app-divinecenter`](https://github.com/arokha-global/app-divinecenter).

## Stack

Same as app-divinecenter:

| Concern | Package |
| --- | --- |
| State | `flutter_bloc` (Bloc for auth, Cubits for screens) + `equatable` |
| Navigation | `go_router` (`StatefulShellRoute.indexedStack` for tabs) |
| HTTP | `dio` with interceptors (auth, CSRF, error) |
| Secure tokens | `flutter_secure_storage` |
| Images | `cached_network_image`, `shimmer` |
| Tests | `flutter_test`, `bloc_test`, `mocktail` |

## Folder layout

```
lib/
  main.dart
  app/                     App widget, router, route names
  core/
    config/                EnvConfig (--dart-define), AppConfig (business constants)
    constants/             design tokens, colours, copy
    network/               ApiClient, Dio setup, endpoints, JSON helpers,
                           session cookie parser, interceptors/
    session/               SessionEvents (network -> UI "signed out")
    storage/               SecureStorage (JWT, CSRF), LocalStorage (prefs)
    theme/  utils/
  features/
    auth/                  data/ domain/ presentation/ (bloc, pages, widgets)
    accommodation/         data/ presentation/ (cubit, pages, widgets)
    jobs/                  data/ presentation/ (browse, detail, apply with CV upload)
    marketplace/           data/ presentation/ (browse, detail, seller contact)
    saved/                 shared save (heart) for accommodation, jobs, marketplace
    dashboard/             data/ presentation/ (overview, notifications, messages)
    profile/               data/ presentation/ (profile, edit profile)
    shell/                 bottom-tab shell
  shared/                  reusable widgets and models
  l10n/                    ARB strings (generated into l10n/gen)
test/                      logic, bloc and widget tests
```

## Migrated so far

| Website | App | API |
| --- | --- | --- |
| `/signin` | Sign in, with "resend verification" when the email is unverified | `POST /auth/callback/credentials` |
| `/signup`, `/verify-email` | Sign up → check-your-email screen | `POST /auth/signup`, `/auth/verify-email/resend` |
| `/forgot-password` | Send reset link | `POST /auth/forgot-password` |
| `/accommodation` | Browse with search, city / rent / bedroom filters, infinite scroll | `GET /v1/accommodation` |
| `/accommodation/:id` | Gallery, details, save, enquiry form | `GET /v1/accommodation/:id`, `POST …/enquiry`, `/v1/users/me/saved` |
| `/jobs` | Browse with keyword, location and job-type filters (cursor paging). Hidden for now, like on the website (`kHiddenModules`) | `GET /v1/jobs` |
| `/jobs/:id`, `/jobs/:id/apply` | Detail, save, apply with CV upload (guests too, like the website) | `GET /v1/jobs/:id`, `POST /v1/jobs/:id/apply` (multipart) |
| `/marketplace` | Browse with category, condition, max price, city and sort | `GET /v1/marketplace` |
| `/marketplace/:id` | Photos, details, save, contact the seller by phone, WhatsApp or link | `GET /v1/marketplace/:id` |
| `/dashboard` | Greeting, stats, profile completeness checklist, my listings, latest notifications; unread badges on Messages and the bell | `/v1/users/me/listings`, `/v1/dashboard/overview`, `/v1/notifications`, `/v1/notifications/unread-count`, `/v1/messages/unread-count` |
| `/dashboard/notifications` | Grouped by day, All / Unread tabs, mark read / mark all read, links open the matching screen; Preferences page with the email switch and in-app / email per category | `/v1/notifications?page=`, `PATCH /v1/notifications/…`, `/v1/notifications/preferences`, `PATCH /v1/users/me` (emailDigest) |
| `/dashboard/messages` | Inbox and threads: unread counts, day dividers, load older, safety tip, sending with Retry / Discard, 15-second refresh while open; "Message the owner" sheet on accommodation, marketplace, car, event and adviser pages (hidden on your own listing) | `/v1/messages/threads…`, `/v1/messages/unread-count` |
| `/dashboard/profile` | Profile, edit, sign out | `GET/PATCH /v1/users/me` |
| (none) | **Explore** hub, opened from the Stays and Dashboard app bars | none |
| `/events` | Browse with search, category, city, dates, free / online only, sort | `GET /v1/events` |
| `/events/:id` | Banner, details, passes info (phone, WhatsApp, links), organiser, related, save, share | `GET /v1/events/:id` |
| `/local-stores` | Browse with search, category and city (server-side, paged) | `GET /v1/local-stores` |
| `/local-stores/:slug` | Address, directions (Google Maps), call / email / website, promo codes with copy, save, share | `GET /v1/local-stores/:slug` |
| `/car-rentals` | Rent / Sell / Both, search, city, transmission, fuel, seats, sort; daily price (rent) or price, year, mileage, MOT (sell) | `GET /v1/car-rentals` |
| `/car-rentals/:id` | Photos, price and deposit, vehicle information, seller call / email, safety tips, save, share | `GET /v1/car-rentals/:id` |
| `/airport-pickup` | Intro, how it works, before-you-submit notes, shared transport links (sign-in only, like the website) | none |
| `/airport-pickup/request` | Request a driver: same fields, options, validation and messages; postcode fills the city (postcodes.io) | `POST /v1/airport-pickup/requests` |
| `/advisory` | Adviser directory: Legal / Financial / Immigration / Career tabs, language, mode, city and max-rate filters, search | `GET /v1/advisers` |
| `/advisory/:id` | Adviser profile, contact (email, phone), related advisers, share, open on website | `GET /v1/advisers/:id` |
| `/dashboard/disputes` | "Report a problem" on accommodation, marketplace, car, event, job, adviser and local store pages (reason, description, up to 5 private evidence files); case list and case page with updates, outcome and replies | `POST`/`GET /v1/disputes`, `POST /v1/disputes/:id/comments`, `POST /v1/upload/document?visibility=private` |
| `/dashboard/partner` | Partner hub: applications and their next step, document expiry reminders, listing, view, enquiry and pickup booking totals; applying and documents open on the website | `GET /v1/partner/dashboard` |
| (listing pages) | Views are reported the way the website does, so owners' view counts include the app | `POST /v1/listing-views` |
| `/dashboard/listings` | My listings across modules: module chips, status filter, search, view, edit (in app for accommodation and marketplace), Mark Sold/Filled, Deactivate, Delete; rejected listings show why they weren't approved, and drafts, rejected and expired listings get Send for review / Resubmit / Renew | `GET /v1/users/me/listings`, `GET /v1/dashboard/listings`, `POST /v1/dashboard/listings/:module/:id/resubmit`, `PATCH`/`DELETE /v1/accommodation/:id`, `DELETE /v1/events/:id` |
| `/dashboard/accommodation/new`, `/dashboard/accommodation/:id/edit` | Post or edit accommodation: the website's 6 steps, postcode lookup (postcodes.io), up to 10 photos | `POST /v1/upload/document`, `POST`/`PATCH /v1/accommodation` |
| `/dashboard/marketplace/new`, `/dashboard/marketplace/:id/edit` | Post or edit a marketplace item: category and subcategory, price in £ (sent in pence), up to 8 photos | `POST /v1/upload/document`, `POST`/`PATCH /v1/marketplace` |
| `/dashboard/onboarding` | First-login wizard: university and city (with the website's suggestions), arrival date, interests, editable summary; Skip for now; opened once per launch from the dashboard until done, and from Profile to edit | `GET /v1/users/me`, `PATCH /v1/users/me/onboarding` |
| Site settings (admin) | Modules an admin switches off disappear from tabs, Explore, the dashboard and the post sheet, and their links show "This service isn't available right now"; maintenance mode shows the website's notice to everyone but admins. Refreshed at launch and when the app returns to the foreground | `GET /v1/settings/public` |
| `/dashboard/saved` | Saved items grouped by type, type chips, open, remove | `GET`/`POST /v1/users/me/saved` |
| `/blog`, `/blog/category/:slug` | Articles newest first, category chips, search, load more | `GET /v1/blogs/public`, `GET /v1/blogs/public/categories` |
| `/blog/:slug` | Article: sections rendered natively from sanitised HTML (no WebView), FAQs, recent posts, share | `GET /v1/blogs/public/:slug` |
| `/loans` | Financial resources hub (category cards) | `GET /v1/financial-resources/categories` |
| `/loans/:guide` | Six guides with the website's text (bank accounts, credit score, credit cards, emergency support, tax, discounts); "Request Financial Support Guidance" form | `POST /v1/financial-resources/advisor-requests` |
| `/local-stores/:slug/claim/:code` | Claim QR (same URL as the website's QR), claim-card download on the website | same |

Tabs: Stays · Jobs · Market · Dashboard · Profile. Messages and notifications open
from the dashboard's app bar. The other services open from **Explore** (compass icon
on the Stays and Dashboard app bars) so the bottom bar stays at five tabs.

Not migrated yet: loans budget planner, scholarships and articles (open on the website),
posting jobs, events, cars and adviser profiles (open on the website), admin.
Google sign-in is built but hidden until the backend endpoint exists (see below).

Notes from the migration:
- Marketplace prices are stored in **pence** (the website divides by 100); rent and
  salaries are in pounds.
- `POST /v1/marketplace/:id/enquiry` is a stub on the backend (returns "sent", stores
  and emails nothing), so the app uses the seller's phone / WhatsApp / link instead,
  as the website does.
- Event ticket prices are in **pence** too (the website's form asks for pence).
  Events have no RSVP or ticketing on the website or the API (the old RSVP collection
  was deprecated), so the app shows the organiser's "For Passes and more Info" contacts.
- `GET /v1/events` only returns upcoming events until a `dateFrom`/`dateTo` is sent;
  then it drops that rule. The app always pairs a "to" date with today as "from".
- Local stores: the website loads only the first 60 stores and filters them in the
  browser; the app filters on the server and pages, so it shows every store. The
  website's "Write a Review", "Report this store" and "Open now" are placeholders
  with no API behind them, so the app leaves them out. Expired promo codes are
  marked "Expired" and cannot be claimed (the website still lists them as active).
- Car prices and deposits are in **pence**. In "Both" mode the website sends the
  daily and buy price caps together and the backend ANDs them, which hides every
  listing of the other type; the app only offers price / year / mileage / MOT
  filters in Rent or Sell mode. Like the website, buyers contact the seller by phone
  or email; `POST /v1/car-rentals/:id/enquiry` exists but nothing on the website uses it.
- My listings: actions match what the API allows. Mark sold and deactivate exist only
  for accommodation; delete only for accommodation and events (marketplace and cars
  have no owner DELETE). Jobs are edited by admins only. The website's Delete calls the
  accommodation endpoint for every module, and its "Pending" filter sends `PENDING`,
  missing `PENDING_REVIEW`; the app filters on the device instead. With no module
  filter the API returns at most 50 listings per module.
- Polish: every list and detail screen has pull-to-refresh, an error state with Retry,
  an empty state and a loading skeleton. Icon buttons carry tooltips (screen-reader
  labels). System text size is respected, not clamped; `test/text_scaling_test.dart` renders
  the list cards at 200% on a 360 px phone. Links to settledhub.com open in a browser tab
  so verified App Links cannot loop back into the app.
- Posting: same fields, options and payload as the website's create forms. New listings
  go in as `PENDING_REVIEW`; edits leave the status alone, as the website does, so an
  edited live listing stays live without another review. Photos upload one by one
  before the listing is saved. The website labels rent and deposit in €; the app uses
  £ (the API stores pounds). Supporting documents are left to the website. Jobs,
  events, cars and advisers are still posted on the website.
- Saved: `GET /v1/users/me/saved` has no lookup for `STORE`, so saved local stores
  always come back "unavailable" (backend bug); the website also links them by id,
  but store pages are by slug.
- Blog: section content is HTML from the admin editor. `SafeHtml` keeps text, headings,
  lists, quotes, code, images (http/https) and links (http/https/mailto/tel and site
  paths) and drops everything else, including scripts, styles, iframes and forms.
  Opening an article counts a view on the backend, as on the website.
- Advisory: `GET /v1/advisers` returns every active adviser unpaged, so the app (like
  the website) filters on the device. Advisers are not a saved-item type. The website's
  "Connect"/booking dialog sends nothing to the backend, so the app shows the adviser's
  contact details instead of a booking form.
- Loans: the website's `/loans` is financial resources, not the loan-referral API
  (`/v1/loan-referrals/*`), which no website page uses. Guide text is bundled in
  `financial_guides_content.dart`, copied from the website pages.
- Airport pickup: the website puts every `/airport-pickup` page behind sign-in and
  so does the app, although `POST /v1/airport-pickup/requests` also accepts guests.
  `maxBudget` is sent in pounds (the backend stores pence). "View my requests" opens
  the website's `/dashboard/bookings` until the app has a bookings screen.
- Job CVs must be PDF, Word, Markdown or an image, up to 5 MB. The app sets the
  file's MIME type explicitly because the backend checks it.

## How sign-in works (no backend changes needed)

The backend sends the session JWT only as a cookie (`__Host-sh.session` / `sh.session`).
Its `JwtAuthGuard` also accepts `Authorization: Bearer`. So the app works like this:

1. It posts credentials and reads the JWT out of `Set-Cookie` (`core/network/session_cookies.dart`).
2. It stores the JWT in secure storage and sends it as `Bearer` on every call (`AuthInterceptor`).
3. It satisfies the double-submit CSRF check on writes by sending the same token as the
   `sh.csrf` cookie and the `x-csrf-token` header. It gets a fresh token and retries once
   when the server returns a 403 (`CsrfInterceptor`).
4. There is no refresh token. When the JWT expires, or a protected call returns 401,
   the app clears the session and returns the user to sign-in with a short message.

### Google sign-in (behind a flag)

"Continue with Google" on sign-in and sign-up uses `google_sign_in` to get an ID token
and posts it to `POST /auth/google/mobile`. That endpoint returns the same session
cookies as email sign-in. **The endpoint does not exist yet**: the proposal, with code,
is in [docs/backend/google-mobile-auth.md](docs/backend/google-mobile-auth.md). The
button appears only when the build passes `--dart-define=GOOGLE_WEB_CLIENT_ID=...` (and
`GOOGLE_IOS_CLIENT_ID` on iOS), so the app is safe to ship before then.

Suggested later backend improvement: return `{ token }` in the login body for mobile
clients and skip CSRF for bearer-authenticated requests. That removes the cookie parsing.

## Getting started

CI (`.github/workflows/ci.yml`) runs `flutter analyze` and `flutter test` on every push
to main and every pull request, checks the generated localizations are committed,
then builds a debug APK.

```bash
git clone https://github.com/arokha-global/settledhub-app
cd settledhub-app
scripts/bootstrap.sh          # pub get, gen-l10n, analyze, test
flutter run                   # defaults to https://settledhub.com/api
```

Point at another backend (for example local NestJS on port 5000 from an Android emulator):

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
```

Release APK: `scripts/build_apk.sh`.

## Design

Colours, radii and fonts follow the website's `qa` branch (`src/styles/globals.css`):
Harbour Blue `#0B3D91` actions, calm light surfaces (`#F7F8FA`, warm sand `#FAF8F4`), Nunito,
and the same light and dark palettes. Read colours with `context.colors` (`lib/core/constants/app_colors.dart`)
so screens follow the Light / Dark / System choice (Explore and Profile pages, saved on the device).

## Before the first store release

- App id is `com.settledhub.app` on Android and iOS (it cannot change after the first Play upload).
- Icons and splash come from the website's `public/android-chrome-512x512.png` (in `assets/icon/`),
  generated with `dart run flutter_launcher_icons && dart run flutter_native_splash:create`.
  The source is only 512 px; ask design for a 1024 px original before the App Store build.
- Play signing: put the upload key in `android/key.properties` (git-ignored; see
  `android/app/build.gradle.kts`). Without it release builds are debug-signed.
- Deep links: host the two files in [docs/deep-links](docs/deep-links/README.md) on the website
  and turn on Associated Domains for the App ID.

# settledhub.com → Flutter app: migration report

Status on 11 Dec 2026, `main` of arokha-global/settledhub-app. `flutter analyze` is
clean, 157 tests pass, and CI runs both, plus a debug Android build, on every push.
The README's "Migrated so far" table lists each screen with its website page and API.

## What was migrated

| Area | In the app |
| --- | --- |
| Account | Email sign-in and sign-up, verification resend, forgot password, profile and edit, sign out. Google sign-in is built behind a flag (see below). |
| Accommodation | Browse with filters, detail with gallery, save, enquiry, post (6 steps, photos, postcode lookup) and edit. |
| Jobs | Browse, detail, save, apply with CV upload. |
| Marketplace | Browse with filters, detail, contact the seller, post (photos) and edit. |
| Events, local stores, car rentals | Browse with filters, detail, save, share. Store QR claim. |
| Airport pickup | Info page and the full request form. |
| Advisory and financial resources | Adviser directory and profiles. The six money guides, plus the guidance-request form. |
| Blog | List, categories, search, articles rendered natively from sanitised HTML. |
| Dashboard | Stats, notifications, saved items grouped by type, my listings (mark sold, deactivate, delete where the API allows). |
| Platform | App id `com.settledhub.app` on Android and iOS. Icons and splash from the website's mark. App Links and Universal Links for 14 path groups. Pull-to-refresh, error and empty states, tooltips, layouts checked at 200% text. GitHub Actions CI. |

## Skipped, and why

| Item | Why |
| --- | --- |
| Messages | No messaging API exists; the website shows the same empty state. |
| Posting jobs, events, cars, adviser profiles | Out of scope for Phase 4 (accommodation and marketplace only). The app opens the website for these. |
| Accommodation supporting documents | Optional on the website; left to the website for now. |
| Loans budget planner, scholarships, articles | Website-only tools and content with no API; the app opens them on the website. |
| Adviser booking | The website's booking dialog sends nothing to the backend. The app shows the adviser's contact details instead. |
| Marketplace enquiry form | `POST /v1/marketplace/:id/enquiry` is a stub. The app uses phone, WhatsApp or link, as the website does. |
| Event RSVP and tickets | Not offered by the website or the API. |
| Store reviews, reports, "Open now" | Website placeholders with no API. |
| Admin | Not planned for the app. |

## Backend and website issues

### Security: fix first

1. **Moderation bypass (mass assignment).** Accommodation and marketplace create and
   PATCH `$set` the raw request body. An owner can send `approvalStatus: "ACTIVE"` and
   publish without review, or change `viewCount`, `userId` and similar fields. Use
   whitelisted DTOs.
2. **Google account takeover risk.** `validateOrCreateOAuthUser` links a Google sign-in
   to any existing account with that email and marks it verified. A password set by
   whoever pre-registered the address keeps working. The fix is in
   `docs/backend/google-mobile-auth.md`.
3. **Blog leaks author email.** The public blog detail endpoint returns the whole
   document, including `authorEmail`.
4. **Unapproved listings are public.** `GET /v1/accommodation/:id` doesn't filter by
   approval status, so pending, rejected and draft listings open by id.

### Bugs

5. Edits don't send a listing back to review: an edited live listing stays live (website and app).
6. `GET /v1/users/me/saved` has no `STORE` lookup, so saved stores show as unavailable.
   The website also links saved stores by id, but store pages are by slug.
7. `GET /v1/users/me/listings` returns lowercase module names and caps each module at
   50 when no module filter is sent.
8. Website My listings: Delete calls the accommodation endpoint for every module. The
   "Pending" filter misses `PENDING_REVIEW`.
9. Marketplace and car rentals have no owner DELETE.
10. Airport pickup: guest requests capture no email. The website requires sign-in, but
    the API allows guests.
11. Events: `GET /v1/events` stops hiding past events once any date filter is sent.
12. Car rentals "Both" mode ANDs the daily and buy price caps, which hides every listing
    of the other type.
13. Website copy: the accommodation form shows rent and deposit in € (the API stores
    pounds). The marketplace title example reads "MacConnect Pro".
14. Website local stores load only the first 60 stores. Expired promo codes are shown
    as active.

### Stubs and unused APIs

15. `POST /v1/marketplace/:id/enquiry` stores and emails nothing.
16. `POST /v1/car-rentals/:id/enquiry` and `/v1/loan-referrals/*` exist, but no website page uses them.

## Before the first store release

- **Google sign-in:** build `POST /auth/google/mobile` from
  `docs/backend/google-mobile-auth.md`. Create the Android and iOS OAuth clients, then
  build with `--dart-define=GOOGLE_WEB_CLIENT_ID=…` (and `GOOGLE_IOS_CLIENT_ID` on iOS).
  The button stays hidden until then.
- **Deep links:** host `assetlinks.json` and `apple-app-site-association` on
  settledhub.com (`docs/deep-links/README.md`). Fill in the signing SHA-256 values and
  the Team ID. Turn on Associated Domains for the App ID.
- **Android signing:** create `android/key.properties` with the upload key.
- **Icon:** the website's icon is 512 px. A 1024 px original would give a sharper App Store icon.
- **Device testing:** posting with photos, Google sign-in and deep links have been
  tested in code and on a debug build only, not on real phones.

## Next step

Fix security items 1 to 4 on the backend. Then add `POST /auth/google/mobile` and host
the deep-link files. With those done, the app is ready for a closed test on Play
(internal track) and TestFlight.

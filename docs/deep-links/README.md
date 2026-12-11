# Deep links: files the website must host

Links to `https://settledhub.com/...` open the app when it is installed, for these paths
(and everything under them):

`/accommodation`, `/jobs`, `/marketplace`, `/events`, `/local-stores`, `/car-rentals`,
`/advisory`, `/loans`, `/blog`, `/airport-pickup`, `/dashboard/saved`,
`/dashboard/listings`, `/dashboard/messages`, `/dashboard/notifications`

The same list is in three places; keep them in step:
- `lib/app/routes/deep_links.dart` (`kLinkedPrefixes`),
- `android/app/src/main/AndroidManifest.xml` (App Links intent filter),
- `apple-app-site-association` here.

Sign-in, sign-up, email verification and password-reset links stay on the website.

Website pages under those paths that the app has no screen for open a page that hands
the link back to the website in a browser tab. These are `/accommodation/partner/...`,
`/car-rentals/new-listing`, blog previews, `/loans/budget|scholarships|articles`,
airport driver pages and `/dashboard/listings/:id`. The app also opens its own website
links in a browser tab (not the default browser app), so a verified link cannot loop
back into the app.

## 1. `https://settledhub.com/.well-known/assetlinks.json` (Android)

Copy [assetlinks.json](assetlinks.json) and fill in the SHA-256 fingerprints:
- **Play app signing key**: Play Console → the app → Test and release → App integrity →
  App signing key certificate → SHA-256.
- **Upload key** (for builds installed outside Play):
  `keytool -list -v -keystore upload-keystore.jks -alias upload`.

## 2. `https://settledhub.com/.well-known/apple-app-site-association` (iOS)

Copy [apple-app-site-association](apple-app-site-association) and replace
`REPLACE_WITH_TEAM_ID` with the Apple Developer Team ID (Membership details). The file
has **no extension**.

## How to serve them (Next.js, frontend-settledhub)

Put both files in `public/.well-known/`. Then, in `next.config`, serve the Apple one
as JSON:

```js
async headers() {
  return [
    {
      source: '/.well-known/apple-app-site-association',
      headers: [{ key: 'Content-Type', value: 'application/json' }],
    },
  ];
}
```

Requirements:
- HTTPS, status 200, no redirects.
- Not behind sign-in or middleware that rewrites `/.well-known/*`. Check
  `src/middleware.ts` matchers.
- `www.settledhub.com` 308-redirects to the bare domain, so only `settledhub.com` is
  claimed. Links to `www.` open in the browser.

Check after deploying:

```
curl -sI https://settledhub.com/.well-known/assetlinks.json
curl -sI https://settledhub.com/.well-known/apple-app-site-association
adb shell pm verify-app-links --re-verify com.settledhub.app
adb shell pm get-app-links com.settledhub.app
```

## Apple set-up

Turn on **Associated Domains** for the App ID `com.settledhub.app` in the Apple Developer
portal. `ios/Runner/Runner.entitlements` already lists `applinks:settledhub.com`, and
signing fails until the capability is on.

## Try a link without the website files

```
adb shell am start -a android.intent.action.VIEW -d "https://settledhub.com/blog" com.settledhub.app
xcrun simctl openurl booted "https://settledhub.com/blog"
```

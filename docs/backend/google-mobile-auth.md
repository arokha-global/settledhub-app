# Proposal: `POST /auth/google/mobile` (backend-settledhub)

The app's "Continue with Google" button (sign-in and sign-up) is built but hidden until
this endpoint exists and the client IDs are passed at build time. The web flow
(`GET /auth/google` → `/auth/google/callback`) cannot be used from the app: it ends in a
redirect to the website with a cookie set on the website's domain.

The design follows the endpoint already running in backend-divineCenter
(`auth.service.ts` `verifyGoogleIdToken`, `auth.controller.ts` `googleMobileLogin`),
adapted to settledhub's cookie session.

## Contract

```
POST /api/auth/google/mobile
{ "idToken": "<Google ID token from google_sign_in>" }
```

- **200**: same as `POST /auth/callback/credentials`. It sets the `sh.session` (or
  `__Host-sh.session`) and `sh.csrf` cookies, with body `{ data: { url: "/" } }`. The app
  already reads these cookies for email sign-in, so no other change is needed.
- **400** `Google Sign-In is not configured on the server. Please contact support.`
- **401** `Invalid or expired Google token`
- **401** `Your Google email is not verified`

The path is already CSRF-exempt: the `/api/auth/google` prefix covers it.

## Code

`src/auth/dto/google-mobile.dto.ts`

```ts
import { IsString, MinLength } from 'class-validator';

export class GoogleMobileDto {
  @IsString()
  @MinLength(20)
  idToken: string;
}
```

`src/auth/auth.service.ts` (`npm i google-auth-library`)

```ts
import { OAuth2Client, type TokenPayload } from 'google-auth-library';

private googleVerifier?: OAuth2Client;

/** Any configured client may be the audience; google_sign_in mints tokens for the web client. */
private googleAudiences(): string[] {
  return [process.env.GOOGLE_CLIENT_ID, process.env.GOOGLE_ANDROID_CLIENT_ID, process.env.GOOGLE_IOS_CLIENT_ID]
    .filter((id): id is string => !!id && id.trim() !== '');
}

async verifyGoogleIdToken(idToken: string): Promise<OAuthProfile> {
  const audience = this.googleAudiences();
  if (audience.length === 0) {
    throw new BadRequestException('Google Sign-In is not configured on the server. Please contact support.');
  }
  this.googleVerifier ??= new OAuth2Client();
  let payload: TokenPayload | undefined;
  try {
    payload = (await this.googleVerifier.verifyIdToken({ idToken, audience })).getPayload();
  } catch {
    throw new UnauthorizedException('Invalid or expired Google token');
  }
  if (!payload?.sub || !payload.email) {
    throw new UnauthorizedException('Google token did not contain the required profile fields');
  }
  if (payload.email_verified !== true) {
    throw new UnauthorizedException('Your Google email is not verified');
  }
  return {
    provider: 'GOOGLE',
    providerId: payload.sub,
    email: payload.email,
    name: payload.name || payload.email,
    avatar: payload.picture,
  };
}
```

`src/auth/auth.controller.ts`. Move the token-and-cookie block in `login` into a
private `startSession(res, user)` and call it from both:

```ts
@Post('google/mobile')
@HttpCode(HttpStatus.OK)
async googleMobile(@Body() dto: GoogleMobileDto, @Res({ passthrough: true }) res: Response) {
  const profile = await this.authService.verifyGoogleIdToken(dto.idToken);
  const user = await this.authService.validateOrCreateOAuthUser(profile);
  this.startSession(res, user); // signToken + setSessionCookie + issueCsrfToken, as in login()
  return { data: { url: '/' } };
}
```

Rate-limit it like `callback/credentials` if that route has a throttle.

## Fix to make at the same time

`validateOrCreateOAuthUser` signs in to any existing account with the same email and
marks it verified. If someone registered that email with a password but never
verified it, their password still works after the real owner signs in with Google.
That lets anyone pre-register a victim's address and keep access. Do what
backend-divineCenter does: when the matched account was **unverified**, replace
its password with a random hash (and clear any phone or profile data the squatter
set) before marking it verified. This applies to the web redirect flow too.

## Google Cloud and build set-up (when credentials are ready)

1. In the Google Cloud project that holds the website's `GOOGLE_CLIENT_ID` (web
   client), create:
   - an **Android** OAuth client for package `com.settledhub.app`, with the SHA-1 of
     the debug key, the upload key and the Play app-signing key;
   - an **iOS** OAuth client for bundle `com.settledhub.app`.
2. Backend env: `GOOGLE_ANDROID_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID` (optional; the web
   client is the usual audience).
3. App build:
   ```
   flutter build appbundle --dart-define=GOOGLE_WEB_CLIENT_ID=<web client id>
   flutter build ipa --dart-define=GOOGLE_WEB_CLIENT_ID=<web> --dart-define=GOOGLE_IOS_CLIENT_ID=<ios>
   ```
   On iOS, also add the reversed iOS client ID
   (`com.googleusercontent.apps.<...>`) to `CFBundleURLSchemes` in
   `ios/Runner/Info.plist`.

Without `GOOGLE_WEB_CLIENT_ID` the button is not shown, so shipping before the
backend is ready is safe.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/app/routes/app_router.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/api_endpoints.dart';
import 'package:settledhub_app/core/network/interceptors/auth_interceptor.dart';
import 'package:settledhub_app/core/network/interceptors/csrf_interceptor.dart';
import 'package:settledhub_app/core/network/interceptors/error_interceptor.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/core/network/session_cookies.dart';
import 'package:settledhub_app/core/utils/formatters.dart';
import 'package:settledhub_app/core/utils/validators.dart';
import 'package:settledhub_app/features/accommodation/data/models/accommodation_model.dart';
import 'package:settledhub_app/features/accommodation/data/repositories/accommodation_repository.dart';
import 'package:settledhub_app/features/auth/data/models/user_model.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:settledhub_app/features/dashboard/data/models/dashboard_models.dart';

String jwt(Map<String, dynamic> payload) {
  String seg(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${seg({'alg': 'HS256'})}.${seg(payload)}.sig';
}

DioException dioError(int status, dynamic body) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    response: Response(requestOptions: req, statusCode: status, data: body),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  group('SessionCookies', () {
    test('reads the secure session cookie and csrf from Set-Cookie', () {
      final headers = [
        '__Host-sh.session=eyJ.abc.def; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=2592000',
        'sh.csrf=deadbeef; Path=/; Secure; SameSite=Strict',
      ];
      expect(SessionCookies.sessionToken(headers), 'eyJ.abc.def');
      expect(SessionCookies.csrfToken(headers), 'deadbeef');
    });

    test('ignores cleared cookies and reads the plain-http name', () {
      final headers = [
        'next-auth.session-token=; Path=/; Expires=Thu, 01 Jan 1970 00:00:00 GMT',
        'sh.session=tok123; Path=/; HttpOnly',
      ];
      expect(SessionCookies.sessionToken(headers), 'tok123');
    });

    test('splits a folded header without breaking on Expires commas', () {
      final headers = ['sh.session=a1; Expires=Wed, 21 Oct 2026 07:28:00 GMT; Path=/, sh.csrf=c2; Path=/'];
      expect(SessionCookies.sessionToken(headers), 'a1');
      expect(SessionCookies.csrfToken(headers), 'c2');
    });

    test('returns null without a session cookie', () {
      expect(SessionCookies.sessionToken(['sh.csrf=x']), isNull);
      expect(SessionCookies.sessionToken(null), isNull);
    });
  });

  group('AuthInterceptor.isExpired', () {
    final now = DateTime(2026, 12, 10, 12);
    test('future exp is valid, past exp is expired', () {
      final future = jwt({'exp': now.add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000});
      final past = jwt({'exp': now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/ 1000});
      expect(AuthInterceptor.isExpired(future, now), isFalse);
      expect(AuthInterceptor.isExpired(past, now), isTrue);
    });

    test('within the 30s skew counts as expired', () {
      final soon = jwt({'exp': now.add(const Duration(seconds: 10)).millisecondsSinceEpoch ~/ 1000});
      expect(AuthInterceptor.isExpired(soon, now), isTrue);
    });

    test('garbage is not treated as expired', () {
      expect(AuthInterceptor.isExpired('not-a-jwt', now), isFalse);
    });
  });

  group('CSRF rules', () {
    test('writes need a token unless exempt', () {
      expect(CsrfInterceptor.needsToken(RequestOptions(path: '/v1/accommodation/1/enquiry', method: 'POST')), isTrue);
      expect(CsrfInterceptor.needsToken(RequestOptions(path: '/v1/users/me', method: 'PATCH')), isTrue);
      expect(CsrfInterceptor.needsToken(RequestOptions(path: '/v1/accommodation', method: 'GET')), isFalse);
      expect(CsrfInterceptor.needsToken(RequestOptions(path: '/auth/signup', method: 'POST')), isFalse);
      expect(CsrfInterceptor.needsToken(RequestOptions(path: '/auth/verify-email/resend', method: 'POST')), isFalse);
    });

    test('detects the backend CSRF 403', () {
      final err = dioError(403, {
        'error': {'code': 'FORBIDDEN', 'message': 'Invalid or missing CSRF token'},
      });
      expect(CsrfInterceptor.isCsrfFailure(err), isTrue);
      expect(CsrfInterceptor.isCsrfFailure(dioError(403, {'error': {'message': 'Nope'}})), isFalse);
    });

    test('auth paths skip the bearer token except session', () {
      expect(ApiEndpoints.isAuthPath('/auth/callback/credentials'), isTrue);
      expect(ApiEndpoints.isAuthPath('/auth/session'), isFalse);
      expect(ApiEndpoints.isAuthPath('/v1/users/me'), isFalse);
    });
  });

  group('ErrorInterceptor', () {
    test('uses the backend error envelope', () {
      final err = dioError(401, {
        'error': {'code': 'UNAUTHORIZED', 'message': 'Please verify your email address'},
      });
      expect(ErrorInterceptor.userMessage(err), 'Please verify your email address');
      expect(ErrorInterceptor.backendCode(err), 'UNAUTHORIZED');
    });

    test('prefers field messages', () {
      final err = dioError(400, {
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Validation failed',
          'fields': {'email': 'Invalid email address'},
        },
      });
      expect(ErrorInterceptor.userMessage(err), 'Invalid email address');
    });

    test('hides raw server errors', () {
      expect(ErrorInterceptor.userMessage(dioError(500, {'error': {'message': 'Mongo exploded'}})),
          'Server error. Please try again later.');
    });
  });

  group('Models', () {
    test('UserModel keeps only approved roles', () {
      final u = UserModel.fromJson({
        '_id': 'u1',
        'name': 'Asha Patel',
        'email': 'asha@uni.ac.uk',
        'emailVerified': true,
        'roles': [
          {'role': 'USER', 'status': 'APPROVED'},
          {'role': 'EMPLOYER', 'status': 'PENDING'},
        ],
      });
      expect(u.id, 'u1');
      expect(u.roles, ['USER']);
      expect(u.firstName, 'Asha');
      expect(UserModel.fromJson(u.toJson()), u);
    });

    test('Accommodation parses detail payload with populated host', () {
      final a = Accommodation.fromJson({
        '_id': 'a1',
        'title': 'Ensuite near campus',
        'address': {'street': '1 Oxford Rd', 'city': 'Manchester', 'postcode': 'M13 9PL', 'nearestUni': 'UoM'},
        'bedrooms': '2',
        'rentPerWeek': 180,
        'billsIncluded': ['Water', 'Wifi'],
        'imageUrls': ['/uploads/a.jpg', 'https://cdn.example.com/b.jpg'],
        'availableFrom': '2027-01-05T00:00:00.000Z',
        'userId': {'_id': 'u9', 'name': 'Tom Host'},
      });
      expect(a.bedrooms, 2);
      expect(a.locationLabel, 'Manchester, M13 9PL');
      expect(a.imageUrls.first, 'https://settledhub.com/uploads/a.jpg');
      expect(a.imageUrls.last, 'https://cdn.example.com/b.jpg');
      expect(a.hostName, 'Tom Host');
      expect(a.hasBillsIncluded, isTrue);
      expect(a.rentPerMonth!.round(), 780);
    });

    test('Accommodation tolerates legacy boolean billsIncluded and missing fields', () {
      final a = Accommodation.fromJson({'_id': 'x', 'billsIncluded': true});
      expect(a.title, 'Untitled listing');
      expect(a.billsIncluded, ['All bills']);
      expect(a.coverImage, isNull);
    });

    test('Paged reads meta', () {
      final p = Paged.fromJson(
        {
          'data': [
            {'_id': '1', 'title': 'A'},
          ],
          'meta': {'total': 41, 'limit': 20, 'page': 2},
        },
        Accommodation.fromJson,
      );
      expect(p.total, 41);
      expect(p.page, 2);
      expect(p.hasMore, isTrue);
    });

    test('Enquiry body matches the schema', () {
      final body = EnquiryRequest(
        fullName: ' Asha ',
        email: 'a@b.co',
        phone: '07123456789',
        moveInDate: DateTime(2027, 1, 5, 15),
        message: '  ',
      ).toJson();
      expect(body['fullName'], 'Asha');
      expect(body['moveInDate'], '2027-01-05T00:00:00.000Z');
      expect(body.containsKey('message'), isFalse);
    });

    test('filters build the list query', () {
      const f = AccommodationFilters(search: 'leeds', bedrooms: 2);
      expect(f.toQuery()['search'], 'leeds');
      expect(f.activeCount, 1);
      expect(f.copyWith(clearBedrooms: true).bedrooms, isNull);
    });

    test('AppNotification and MyListing parse', () {
      final n = AppNotification.fromJson({'_id': 'n1', 'type': 'listing', 'title': 'T', 'message': 'M'});
      expect(n.isRead, isFalse);
      expect(n.copyWith(isRead: true).isRead, isTrue);
      final l = MyListing.fromJson({'id': 'l1', 'listingType': 'ACCOMMODATION', 'title': 'Room', 'status': 'ACTIVE'});
      expect(l.isLive, isTrue);
    });
  });

  group('Router redirect', () {
    final user = UserModel.fromJson({'_id': 'u', 'email': 'e@x.co', 'name': 'E'});

    test('signed-out users can browse but not open the dashboard', () {
      const out = AuthUnauthenticated();
      expect(authRedirect(out, Uri.parse('/accommodation')), isNull);
      expect(authRedirect(out, Uri.parse('/accommodation/abc')), isNull);
      expect(authRedirect(out, Uri.parse('/dashboard')), RouteNames.signInFrom('/dashboard'));
    });

    test('signed-in users leave sign-in for where they came from', () {
      final inState = AuthAuthenticated(user);
      expect(authRedirect(inState, Uri.parse('/signin?from=%2Faccommodation%2Fabc')), '/accommodation/abc');
      expect(authRedirect(inState, Uri.parse('/signin')), RouteNames.dashboard);
      expect(authRedirect(inState, Uri.parse('/signin?from=https://evil.example')), RouteNames.dashboard);
      expect(authRedirect(inState, Uri.parse('/dashboard')), isNull);
    });

    test('no redirect while the session is being restored', () {
      expect(authRedirect(const AuthInitial(), Uri.parse('/dashboard')), isNull);
    });
  });

  group('Utils', () {
    test('validators follow the backend DTO rules', () {
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.email('nope'), isNotNull);
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
      expect(Validators.name('A'), isNotNull);
    });

    test('formatters', () {
      expect(Formatters.perWeek(180), '£180/week');
      expect(Formatters.label('PRIVATE_ROOM'), 'Private room');
      expect(Formatters.initials('Asha Rani Patel'), 'AP');
      expect(AuthBloc.isUnverified('Please verify your email address'), isTrue);
    });
  });
}

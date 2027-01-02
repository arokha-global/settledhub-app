import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/app/routes/app_router.dart';
import 'package:settledhub_app/app/routes/deep_links.dart';
import 'package:settledhub_app/app/routes/web_fallback_page.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';

import 'helpers/signed_out.dart';

void main() {
  test('website-only pages under linked paths go back to the website', () {
    for (final p in [
      '/accommodation/partner/abc',
      '/car-rentals/new-listing',
      '/blog/preview/draft',
      '/blog/s/tok123',
      '/loans/budget',
      '/loans/scholarships',
      '/loans/articles/isa-guide',
      '/airport-pickup/driver42',
      '/dashboard/listings/abc',
      '/dashboard/listings/abc/edit',
    ]) {
      expect(isWebOnlyPath(p), isTrue, reason: p);
    }
    for (final p in [
      '/accommodation',
      '/accommodation/partner/2051',
      '/accommodation/abc',
      '/car-rentals/abc',
      '/blog/my-post',
      '/blog/category/visas',
      '/loans',
      '/loans/credit-cards',
      '/airport-pickup/request',
      '/dashboard/listings',
      '/local-stores/shop/claim/XYZ',
    ]) {
      expect(isWebOnlyPath(p), isFalse, reason: p);
    }
  });

  test('the router sends web-only links to the fallback, before sign-in checks', () {
    expect(
      authRedirect(const AuthUnauthenticated(), Uri.parse('/loans/budget?x=1')),
      '/web?path=%2Floans%2Fbudget%3Fx%3D1',
    );
    expect(authRedirect(const AuthUnauthenticated(), Uri.parse('/web?path=/loans/budget')), isNull);
    expect(authRedirect(const AuthUnauthenticated(), Uri.parse('/blog/a-post')), isNull);
    expect(websiteUriFor('/loans/budget').toString(), 'https://settledhub.com/loans/budget');
  });

  test('Android manifest and apple-app-site-association claim the same paths as the app', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final android = RegExp(r'android:pathPrefix="([^"]+)"').allMatches(manifest).map((m) => m[1]).toList();
    expect(android, kLinkedPrefixes);

    final aasa = jsonDecode(File('docs/deep-links/apple-app-site-association').readAsStringSync()) as Map;
    final components = ((aasa['applinks'] as Map)['details'] as List).single['components'] as List;
    final ios = components.where((c) => c['exclude'] != true).map((c) => c['/'] as String);
    expect(ios.where((p) => !p.endsWith('/*')).toList(), kLinkedPrefixes);
    expect(ios.where((p) => p.endsWith('/*')).map((p) => p.substring(0, p.length - 2)).toList(), kLinkedPrefixes);
  });

  testWidgets('fallback page offers the website link and a way back', (tester) async {
    await tester.pumpWidget(signedOutApp(const WebFallbackPage(path: '/loans/budget', autoOpen: false)));
    expect(find.text('This page opens on settledhub.com'), findsOneWidget);
    expect(find.text('https://settledhub.com/loans/budget'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Open on website'), findsOneWidget);
    expect(find.text('Back to the app'), findsOneWidget);
  });
}

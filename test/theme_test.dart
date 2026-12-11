import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/core/constants/app_colors.dart';
import 'package:settledhub_app/core/storage/local_storage.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/core/theme/theme_cubit.dart';
import 'package:settledhub_app/features/accommodation/data/models/accommodation_model.dart';
import 'package:settledhub_app/features/accommodation/presentation/widgets/accommodation_card.dart';
import 'package:settledhub_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:settledhub_app/features/dashboard/presentation/widgets/listing_status_badge.dart';
import 'package:settledhub_app/shared/widgets/theme_mode_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ThemeCubit> _cubit([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  return ThemeCubit(storage: LocalStorage(await SharedPreferences.getInstance()));
}

void main() {
  group('palette', () {
    test('matches the website tokens', () {
      expect(AppColors.light.primary, const Color(0xFF0B3D91));
      expect(AppColors.light.textTertiary, const Color(0xFF475569));
      expect(AppColors.light.background, const Color(0xFFF7F8FA));
      expect(AppColors.light.sand, const Color(0xFFFAF8F4));
      expect(AppColors.dark.background, const Color(0xFF0F172A));
      expect(AppColors.dark.surface, const Color(0xFF1E293B));
      expect(AppColors.dark.primary, const Color(0xFF3B82F6));
    });

    test('both themes carry their palette and Nunito', () {
      expect(AppTheme.light.extension<AppColors>(), AppColors.light);
      expect(AppTheme.dark.extension<AppColors>(), AppColors.dark);
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(AppTheme.light.textTheme.bodyMedium?.fontFamily, 'Nunito');
    });
  });

  group('ThemeCubit', () {
    test('starts light and restores the saved choice', () async {
      final fresh = await _cubit();
      expect(fresh.state, ThemeMode.light);
      await fresh.load();
      expect(fresh.state, ThemeMode.light);

      final saved = await _cubit({'theme': 'dark'});
      await saved.load();
      expect(saved.state, ThemeMode.dark);
    });

    test('saves a new choice and ignores unknown values', () async {
      final cubit = await _cubit({'theme': 'purple'});
      await cubit.load();
      expect(cubit.state, ThemeMode.light);
      await cubit.set(ThemeMode.system);
      expect(cubit.state, ThemeMode.system);
      expect((await SharedPreferences.getInstance()).getString('theme'), 'system');
    });
  });

  testWidgets('the selector switches the app to dark', (tester) async {
    final cubit = await _cubit();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (_, mode) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: Scaffold(
              body: Column(
                children: [
                  const ThemeModeSelector(),
                  Builder(
                    builder: (c) => Text('bg', style: TextStyle(color: c.colors.background)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    Color bg() => tester.widget<Text>(find.text('bg')).style!.color!;
    expect(bg(), AppColors.light.background);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(cubit.state, ThemeMode.dark);
    expect(bg(), AppColors.dark.background);
  });

  testWidgets('cards and status badges render in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: ListView(
            children: [
              const ListingStatusBadge(group: ListingStatusGroup.rejected, label: 'Rejected'),
              AccommodationCard(
                item: Accommodation.fromJson({
                  '_id': 'a1',
                  'title': 'Double room near campus',
                  'rentPerWeek': 150,
                  'address': {'city': 'Leeds'},
                }),
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final badge = tester.widget<Text>(find.text('Rejected'));
    expect(badge.style?.color, AppColors.dark.error);
  });
}

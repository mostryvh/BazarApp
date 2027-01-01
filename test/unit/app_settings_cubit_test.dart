import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/core/helpers/app_theme.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/cubit/app_settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefsHelper.init();
  });

  test('loads persisted theme and language choices', () async {
    SharedPreferences.setMockInitialValues({
      SharedPrefsHelper.appThemeModeKey: 'dark',
      SharedPrefsHelper.appLocaleKey: 'ar',
    });
    await SharedPrefsHelper.init();

    final cubit = AppSettingsCubit();
    addTearDown(cubit.close);

    expect(cubit.state.themeMode, ThemeMode.dark);
    expect(cubit.state.locale, const Locale('ar'));
  });

  test('updates state immediately and persists theme and language', () async {
    final cubit = AppSettingsCubit();
    addTearDown(cubit.close);

    final themeUpdate = cubit.setDarkMode(true);
    expect(cubit.state.themeMode, ThemeMode.dark);
    await themeUpdate;
    expect(
      SharedPrefsHelper.getData(key: SharedPrefsHelper.appThemeModeKey),
      'dark',
    );

    final languageUpdate = cubit.setLanguage('ar');
    expect(cubit.state.locale, const Locale('ar'));
    await languageUpdate;
    expect(
      SharedPrefsHelper.getData(key: SharedPrefsHelper.appLocaleKey),
      'ar',
    );
  });

  test('rejects unsupported language values', () async {
    final cubit = AppSettingsCubit();
    addTearDown(cubit.close);

    expect(() => cubit.setLanguage('fr'), throwsArgumentError);
    expect(cubit.state.locale, const Locale('en'));
  });

  test('provides Arabic translations and English fallback', () {
    expect(AppStrings(const Locale('ar')).text('Settings'), 'الإعدادات');
    expect(AppStrings(const Locale('en')).text('Settings'), 'Settings');
  });

  test('uses the brand primary color in both themes', () {
    const brandColor = Color(0xFF54408C);

    expect(AppTheme.light.colorScheme.primary, brandColor);
    expect(AppTheme.dark.colorScheme.primary, brandColor);
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';

class AppSettingsState {
  final ThemeMode themeMode;
  final Locale locale;

  const AppSettingsState({required this.themeMode, required this.locale});
}

class AppSettingsCubit extends Cubit<AppSettingsState> {
  AppSettingsCubit() : super(_loadSettings());

  static AppSettingsState _loadSettings() {
    final storedTheme = SharedPrefsHelper.getData(
      key: SharedPrefsHelper.appThemeModeKey,
    );
    final storedLocale = SharedPrefsHelper.getData(
      key: SharedPrefsHelper.appLocaleKey,
    );

    return AppSettingsState(
      themeMode: storedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(storedLocale == 'ar' ? 'ar' : 'en'),
    );
  }

  Future<void> setDarkMode(bool enabled) {
    return _updateSettings(
      AppSettingsState(
        themeMode: enabled ? ThemeMode.dark : ThemeMode.light,
        locale: state.locale,
      ),
      key: SharedPrefsHelper.appThemeModeKey,
      value: enabled ? 'dark' : 'light',
    );
  }

  Future<void> setLanguage(String languageCode) {
    if (languageCode != 'ar' && languageCode != 'en') {
      throw ArgumentError.value(languageCode, 'languageCode');
    }

    return _updateSettings(
      AppSettingsState(
        themeMode: state.themeMode,
        locale: Locale(languageCode),
      ),
      key: SharedPrefsHelper.appLocaleKey,
      value: languageCode,
    );
  }

  Future<void> _updateSettings(
    AppSettingsState nextState, {
    required String key,
    required String value,
  }) async {
    final previousState = state;
    emit(nextState);
    try {
      final saved = await SharedPrefsHelper.savePreference(
        key: key,
        value: value,
      );
      if (!saved) {
        throw StateError('Could not save app settings.');
      }
    } catch (_) {
      emit(previousState);
      rethrow;
    }
  }
}

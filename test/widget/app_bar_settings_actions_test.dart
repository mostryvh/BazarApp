import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/app_bar_settings_actions.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/cubit/app_settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefsHelper.init();
  });

  testWidgets('AppBar actions persist language and theme changes', (
    tester,
  ) async {
    final cubit = AppSettingsCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          home: Scaffold(appBar: AppBar(actions: [AppBarSettingsActions()])),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Toggle language'));
    await tester.pumpAndSettle();
    expect(cubit.state.locale, const Locale('ar'));
    expect(
      SharedPrefsHelper.getData(key: SharedPrefsHelper.appLocaleKey),
      'ar',
    );

    await tester.tap(find.byTooltip('Toggle theme'));
    await tester.pumpAndSettle();
    expect(cubit.state.themeMode, ThemeMode.dark);
    expect(
      SharedPrefsHelper.getData(key: SharedPrefsHelper.appThemeModeKey),
      'dark',
    );
  });
}

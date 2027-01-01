import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_application_1/core/helpers/app_theme.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
import 'package:flutter_application_1/cubit/app_settings_cubit.dart';
import 'package:flutter_application_1/cubit/cart_cubit/cart_cubit.dart';
import 'package:flutter_application_1/cubit/main_navigation_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/helpers/app_routes.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await SharedPrefsHelper.init();
  await Hive.initFlutter();
  await Hive.openBox("favorites");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CartCubit()),
        BlocProvider(create: (_) => AppSettingsCubit()),
        BlocProvider(create: (_) => MainNavigationCubit()),
      ],
      child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) {
          return MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            locale: settings.locale,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('en'), Locale('ar')],
            builder: (context, child) {
              final direction = settings.locale.languageCode == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr;
              return Directionality(
                textDirection: direction,
                child: child ?? const SizedBox.shrink(),
              );
            },
            title: "Bazar",
            debugShowCheckedModeBanner: false,
            routes: AppRoutes.getRoutes(),
            initialRoute: AppRoutes.splash,
          );
        },
      ),
    );
  }
}

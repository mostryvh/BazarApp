import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/helpers/app_strings.dart';
import 'package:flutter_application_1/cubit/app_settings_cubit.dart';

class AppBarSettingsActions extends StatelessWidget {
  const AppBarSettingsActions({super.key});

  Future<void> _toggleLanguage(
    BuildContext context,
    AppSettingsCubit cubit,
    String currentLanguage,
  ) async {
    try {
      await cubit.setLanguage(currentLanguage == 'ar' ? 'en' : 'ar');
    } catch (error) {
      debugPrint('Could not change app language: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.of(context)
                .text('Could not save your setting. Please try again.'),
          ),
        ),
      );
    }
  }

  Future<void> _toggleTheme(
    BuildContext context,
    AppSettingsCubit cubit,
    bool isDark,
  ) async {
    try {
      await cubit.setDarkMode(!isDark);
    } catch (error) {
      debugPrint('Could not change app theme: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.of(context)
                .text('Could not save your setting. Please try again.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context
            .findAncestorWidgetOfExactType<BlocProvider<AppSettingsCubit>>() ==
        null) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      builder: (context, state) {
        final cubit = context.read<AppSettingsCubit>();
        final strings = AppStrings.of(context);
        final colors = Theme.of(context).colorScheme;
        final isDark = state.themeMode == ThemeMode.dark;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: strings.text('Toggle language'),
              onPressed: () =>
                  _toggleLanguage(context, cubit, state.locale.languageCode),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(Icons.language, color: colors.onSurface),
                  PositionedDirectional(
                    end: -6,
                    bottom: -5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          state.locale.languageCode == 'ar' ? 'ع' : 'EN',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: strings.text('Toggle theme'),
              onPressed: () => _toggleTheme(context, cubit, isDark),
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: colors.onSurface,
              ),
            ),
          ],
        );
      },
    );
  }
}

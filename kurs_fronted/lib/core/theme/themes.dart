
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:basketmanager/generated/colors.gen.dart';
import 'package:basketmanager/generated/fonts.gen.dart';


part 'theme_test_styles.dart';

class Themes {
  static List<CustomTheme> themes = [light];

  static CustomTheme light = CustomTheme(
    name: 'Light',
    data: ThemeData(
      fontFamily: FontFamily.roboto,
      brightness: Brightness.light,
      canvasColor: ColorName.white,
      primaryColor: ColorName.primary,
      scaffoldBackgroundColor: ColorName.white,
      colorScheme: const ColorScheme.light(
        primary: ColorName.primary,
        secondary: ColorName.secondary,
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        foregroundColor: ColorName.greyPrimary,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: Colors.transparent,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: ColorName.greySuperlight,
      ),
      extensions: [
        ThemeTextStyles.light,
      ],
    ),
  );
}

class CustomTheme {
  final String name;
  final ThemeData data;
  const CustomTheme({required this.name, required this.data});
}

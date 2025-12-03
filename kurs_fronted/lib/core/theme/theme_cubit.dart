import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:basketmanager/core/theme/themes.dart';

class ThemeState {
  final ThemeData themeData;
  final String themeName;
  final int themeIndex;

  const ThemeState({
    required this.themeData,
    required this.themeName,
    required this.themeIndex,
  });

  ThemeState copyWith({ThemeData? themeData, String? themeName, int? themeIndex}) {
    return ThemeState(
      themeData: themeData ?? this.themeData,
      themeName: themeName ?? this.themeName,
      themeIndex: themeIndex ?? this.themeIndex,
    );
  }
}

class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit()
      : super(ThemeState(
          themeData: Themes.light.data,
          themeName: Themes.light.name,
          themeIndex: 0,
        ));

  void setThemeByIndex(int index) {
    if (index < 0 || index >= Themes.themes.length) return;
    final selected = Themes.themes[index];
    emit(ThemeState(themeData: selected.data, themeName: selected.name, themeIndex: index));
  }
}



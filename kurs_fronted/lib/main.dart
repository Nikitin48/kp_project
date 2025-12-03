import 'dart:async';
import 'dart:developer';

import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/router/app_router.dart';
import 'package:basketmanager/core/theme/theme_cubit.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_event.dart';
import 'package:basketmanager/core/services/storage_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';

void main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    
    // Инициализация DI
    configureDependencies();
    
    // Инициализация StorageService
    final storageService = getIt<StorageService>();
    await storageService.init();
    
    runApp(const MainApp());
  }, (error, stackTrace) {
    log(error.toString());
    log(stackTrace.toString());
  });
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appRouter = AppRouter();

    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
        BlocProvider<AuthBloc>(
          create: (_) => getIt<AuthBloc>()..add(const AuthCheckRequested()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, state) {
          return ScreenUtilInit(
            designSize: const Size(375, 812),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (context, child) {
              return MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: state.themeData,
                routerDelegate: appRouter.delegate(),
                routeInformationParser: appRouter.defaultRouteParser(),
              );
            },
          );
        },
      ),
    );
  }
}

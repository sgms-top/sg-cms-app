import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'screens/splash/splash_screen.dart';

class SgCmsApp extends StatelessWidget {
  const SgCmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();

    return Obx(() {
      final branding = app.config.value?.branding;
      return GetMaterialApp(
        title: 'SG APP',
        debugShowCheckedModeBanner: false,
        themeMode: app.themeMode.value,
        theme: AppTheme.buildLight(branding),
        darkTheme: AppTheme.buildDark(branding),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: app.languages.isNotEmpty
            ? app.languages.map((l) => Locale(l.code)).toList()
            : const [Locale('en'), Locale('ar')],
        locale: Locale(app.langCode),
        builder: (context, child) {
          return Directionality(
            textDirection: app.textDirection,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const SplashScreen(),
      );
    });
  }
}

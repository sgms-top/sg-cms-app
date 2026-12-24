import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../core/utils/url_helper.dart';

class AppLogo extends StatelessWidget {
  final double height;
  final bool? forceDarkBackground;
  const AppLogo({super.key, this.height = 48, this.forceDarkBackground});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final isDark =
        forceDarkBackground ?? (Theme.of(context).brightness == Brightness.dark);

    return Obx(() {
      final branding = app.config.value?.branding;
      final url = UrlHelper.resolve(
        isDark ? branding?.logoDark : branding?.logoLight,
      );

      if (UrlHelper.isValidNetworkUrl(url)) {
        return CachedNetworkImage(
          imageUrl: url!,
          height: height,
          fit: BoxFit.contain,
          fadeInDuration: const Duration(milliseconds: 150),
          fadeOutDuration: Duration.zero,
          placeholderFadeInDuration: Duration.zero,
          placeholder: (_, _) => SizedBox(height: height),
          errorWidget: (_, _, _) => _fallback(context),
        );
      }
      return _fallback(context);
    });
  }

  Widget _fallback(BuildContext context) {
    return Image.asset(
      'assets/icon/splash_logo.png',
      height: height,
      fit: BoxFit.contain,
    );
  }
}

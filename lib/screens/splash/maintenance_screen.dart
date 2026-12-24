import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'splash_screen.dart';

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();

    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final msg = app.config.value?.maintenanceMessage;
          return Padding(
            padding: const EdgeInsets.all(28),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(height: 54),
                  const SizedBox(height: 32),
                  Icon(
                    Icons.construction_rounded,
                    size: 72,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    app.tr('maintenance_title'),
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    (msg != null && msg.isNotEmpty)
                        ? msg
                        : app.tr('maintenance_default'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: () => Get.offAll(() => const SplashScreen()),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(app.tr('retry')),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

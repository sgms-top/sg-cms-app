import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/widgets/widgets.dart';

class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key});

  Future<void> _openStore(AppController app) async {
    final url = Platform.isIOS
        ? app.config.value?.iosUrl
        : app.config.value?.androidUrl;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();

    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final latest = app.config.value?.latestVersion;
          return Padding(
            padding: const EdgeInsets.all(28),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(height: 54),
                  const SizedBox(height: 32),
                  Icon(
                    Icons.system_update_rounded,
                    size: 72,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    app.tr('update_required'),
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.tr('update_message'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  if (latest != null && latest.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Chip(label: Text('v$latest')),
                  ],
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: () => _openStore(app),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(app.tr('update_now')),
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

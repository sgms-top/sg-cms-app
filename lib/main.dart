import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:media_kit/media_kit.dart';
import 'app.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  MediaKit.ensureInitialized();

  final appCtrl = Get.put(AppController(), permanent: true);
  Get.put(AuthController(), permanent: true);
  Get.put(DashboardController(), permanent: true);

  await appCtrl
      .bootstrap()
      .timeout(const Duration(seconds: 3), onTimeout: () {});

  await FcmService().initFirebase(fcmConfig: appCtrl.config.value?.fcm);

  runApp(const SgCmsApp());
}

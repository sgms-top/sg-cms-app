import 'package:get/get.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class SessionsController extends GetxController {
  final AuthService _service = AuthService();

  final RxList<SessionItem> sessions = <SessionItem>[].obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      final list = await _service.getSessions();
      sessions.assignAll(list);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> revokeSession(String sessionId) async {
    await _service.revokeSession(sessionId);
    await load();
  }
}

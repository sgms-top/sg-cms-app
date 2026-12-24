import '../../models/user_model.dart';

class Permissions {
  Permissions._();

  static const String tasksView = 'tasks.view';
  static const String tasksCreate = 'tasks.create';
  static const String tasksEdit = 'tasks.edit';
  static const String tasksDelete = 'tasks.delete';
  static const String tasksManage = 'tasks.manage';
  static const String usersManage = 'users.manage';

  static const String submissionsView = 'submissions.view';
  static const String submissionsEdit = 'submissions.edit';

  static const String mediaView = 'media.view';
  static const String mediaCreate = 'media.create';
  static const String mediaEdit = 'media.edit';
  static const String mediaDelete = 'media.delete';
  static const String mediaManage = 'media.manage';

  static const String testimonialsView = 'testimonials.view';
  static const String testimonialsEdit = 'testimonials.edit';
  static const String testimonialsDelete = 'testimonials.delete';
  static const String testimonialsManage = 'testimonials.manage';

  static const String contentView = 'content.view';
  static const String contentCreate = 'content.create';
  static const String contentEdit = 'content.edit';
  static const String contentDelete = 'content.delete';
  static const String contentManage = 'content.manage';
  static const String postsManage = 'posts.manage';

  static const List<String> blogViewAny = [
    contentView,
    contentEdit,
    contentManage,
    postsManage,
  ];

  static const List<String> blogEditAny = [
    contentCreate,
    contentEdit,
    contentManage,
    postsManage,
  ];

  static const List<String> blogDeleteAny = [
    contentDelete,
    contentManage,
    postsManage,
  ];

  static const String downloadsManage = 'downloads.manage';
}

class PermissionHelper {
  PermissionHelper._();

  static bool has(UserModel? user, String slug) {
    if (user == null) return false;
    return user.hasPermission(slug);
  }

  static bool hasAny(UserModel? user, List<String> slugs) {
    if (user == null) return false;
    if (user.hasFullAccess) return true;
    return slugs.any((slug) => user.hasPermission(slug));
  }
}

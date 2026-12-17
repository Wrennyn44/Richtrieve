import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/state/auth_provider.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return SupabaseNotificationRepository();
});

final notificationsStreamProvider = StreamProvider<List<AppNotification>>((
  ref,
) {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null || userId.isEmpty) {
    return Stream.value(const []);
  }
  return ref.watch(notificationRepositoryProvider).watchNotifications(userId);
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsStreamProvider).valueOrNull;
  if (notifications == null) return 0;
  return notifications.where((n) => !n.isRead).length;
});

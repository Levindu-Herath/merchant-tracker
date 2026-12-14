import 'package:merchant_tracker/core/services/system_settings.dart';
import 'package:merchant_tracker/features/notifications/domain/app_notification.dart';
import 'package:merchant_tracker/features/notifications/domain/notification_repository.dart';
import 'package:merchant_tracker/features/notifications/domain/push_primer.dart';
import 'package:merchant_tracker/features/notifications/domain/push_registry.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:mocktail/mocktail.dart';

/// Mock of the inbox repository.
class MockNotificationRepository extends Mock
    implements NotificationRepository {}

/// Mock of the push permission and token registry.
class MockPushRegistry extends Mock implements PushRegistry {}

/// Mock of the one-time explanation flag.
class MockPushPrimer extends Mock implements PushPrimer {}

/// Mock of the system settings opener.
class MockSystemSettings extends Mock implements SystemSettings {}

/// The signed-in merchant's uid in these tests.
const testUid = 'uid-1';

/// An inbox entry about CF0003034.
AppNotification testNotification({
  String id = 'n1',
  String orderId = 'CF0003034',
  OrderStatus status = OrderStatus.outForDelivery,
  bool read = false,
  DateTime? createdAt,
}) => AppNotification(
  id: id,
  orderId: orderId,
  title: 'Order $orderId updated',
  body: status.label,
  toStatus: status,
  read: read,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 14, 4, 30),
);

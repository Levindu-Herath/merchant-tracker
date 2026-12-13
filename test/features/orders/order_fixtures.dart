import 'package:merchant_tracker/features/orders/domain/order.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

/// Order ID of [testOrder].
const testOrderId = 'CF0003086';

/// Merchant of [testOrder].
const testMerchantId = 'MC-0002';

/// CF0003086 from the Postman collection, out for delivery.
final testOrder = Order(
  id: testOrderId,
  status: OrderStatus.outForDelivery,
  codCents: 9698000,
  deliveryChargeCents: 45000,
  weightKg: 0.7,
  createdAt: DateTime.utc(2026, 12, 6, 12, 34, 24),
  merchant: const OrderMerchant(
    name: 'Iphone Store',
    code: testMerchantId,
    pickupAddress: '280, Duplication Road, Colombo 03',
    originCity: 'Colombo 03',
    originWarehouse: 'Colombo Central Hub',
  ),
  customer: const OrderCustomer(
    name: 'Ms. Gayani Perera',
    city: 'Batticaloa',
    email: 'gayani@example.com',
    phone: '0770002809',
    destinationCity: 'Batticaloa',
    destinationWarehouse: 'Batticaloa Hub',
  ),
);

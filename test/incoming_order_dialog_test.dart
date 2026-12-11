import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled/models/order.dart';
import 'package:untitled/widgets/incoming_order_dialog.dart';

void main() {
  testWidgets('IncomingOrderDialog displays itemized details, You Get payout, prep time stepper, and passes chosen prepTime on Accept', (tester) async {
    int? acceptedPrep;
    bool rejected = false;

    final order = OrderModel(
      orderId: '0847abcd-1111-2222-3333-444455556666',
      restaurantName: 'Kamboj Bakery',
      customerName: 'Vikram Singh',
      totalAmount: 950.0,
      hotelNetPayout: 819.0,
      status: 'PLACED',
      paymentMethod: 'ONLINE',
      paymentStatus: 'PAID',
      prepTimeMinutes: 10,
      createdAt: '2026-12-11T14:49:00Z',
      items: [
        OrderItem(id: '1', dishName: 'Pineapple Cake', quantity: 1, unitPrice: 520, subtotal: 520, isVeg: true),
        OrderItem(id: '2', dishName: 'Truffle Bento Cake', quantity: 1, unitPrice: 299, subtotal: 299, isVeg: false),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          splashFactory: InkRipple.splashFactory,
        ),
        home: Scaffold(
          body: IncomingOrderDialog(
            order: order,
            restaurantName: 'Kamboj Bakery',
            pendingCount: 1,
            onAccept: (mins) => acceptedPrep = mins,
            onReject: () => rejected = true,
          ),
        ),
      ),
    );

    expect(find.text('1 new order'), findsOneWidget);
    expect(find.text('#0847ABCD'), findsOneWidget);
    expect(find.text('Kamboj Bakery'), findsOneWidget);
    expect(find.text("Vikram Singh's order"), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('1 x Pineapple Cake'), findsOneWidget);
    expect(find.text('1 x Truffle Bento Cake'), findsOneWidget);
    expect(find.textContaining('819'), findsOneWidget);
    expect(find.textContaining('950'), findsNothing);
    expect(find.text('10 mins'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('15 mins'), findsOneWidget);

    await tester.tap(find.textContaining('Accept Order'));
    await tester.pump();
    expect(acceptedPrep, 15);
    expect(rejected, isFalse);
  });
}
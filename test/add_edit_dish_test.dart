import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:untitled/providers/partner_provider.dart';
import 'package:untitled/screens/add_edit_dish_screen.dart';
import 'package:untitled/models/dish.dart';

void main() {
  testWidgets('AddEditDishScreen renders Add mode correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => PartnerProvider(),
        child: const MaterialApp(
          home: AddEditDishScreen(),
        ),
      ),
    );

    expect(find.text('Add New Dish'), findsOneWidget);
    expect(find.text('Dish Name *'), findsOneWidget);
    expect(find.text('Selling Price (₹) *'), findsOneWidget);
    expect(find.text('Camera / Gallery'), findsOneWidget);
    expect(find.text('Image URL'), findsOneWidget);
    expect(find.text('Pure Veg'), findsOneWidget);
    expect(find.text('Non-Veg'), findsOneWidget);
  });

  testWidgets('AddEditDishScreen renders Edit mode with pre-filled dish details', (WidgetTester tester) async {
    final testDish = Dish(
      id: 'dish_101',
      restaurantId: 'rest_01',
      categoryId: 'cat_01',
      name: 'Paneer Tikka Roll',
      description: 'Spicy grilled cottage cheese roll',
      price: 180.0,
      originalPrice: 220.0,
      discountPercentage: 18.0,
      imageUrl: 'https://images.unsplash.com/photo-1567188040759-fb8a883dc6d8',
      isVeg: true,
      available: true,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => PartnerProvider(),
        child: MaterialApp(
          home: AddEditDishScreen(dish: testDish),
        ),
      ),
    );

    expect(find.text('Edit Dish'), findsOneWidget);
    expect(find.text('Paneer Tikka Roll'), findsOneWidget);
    expect(find.text('180.0'), findsOneWidget);
    expect(find.text('220.0'), findsOneWidget);
  });
}

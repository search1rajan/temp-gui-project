import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shopping_cart/models/product.dart';

class OrderSuccessfully extends StatelessWidget {
  final List<Product> orderedProducts;
  final Map<int, int> quantities;
  final double totalAmount;

  const OrderSuccessfully({
    super.key,
    required this.orderedProducts,
    required this.quantities,
    required this.totalAmount,
  });

  String formatPrice(num price) {
    return NumberFormat('#,##,##0', 'en_IN').format(price);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FC),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 24),

            // Success Icon
            Center(
              child: Container(
                height: 115,
                width: 115,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7E9),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    height: 85,
                    width: 85,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0BAA59),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 65,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Success Heading
            const Text(
              'Your Order has been\naccepted',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF14213D),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Your items have been placed and are on their way to being processed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.blueGrey,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 30),

            // Order Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Details',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF14213D),
                    ),
                  ),

                  const SizedBox(height: 20),

                  ...orderedProducts.map((product) {
                    final quantity = quantities[product.id] ?? 1;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              height: 70,
                              width: 70,
                              child: Image.network(
                                product.imageUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.shopping_bag_outlined,
                                    size: 40,
                                    color: Colors.blueGrey,
                                  );
                                },
                              ),
                            ),
                          ),

                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name.trim(),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Quantity: $quantity',
                                  style: const TextStyle(
                                    color: Colors.blueGrey,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 8),

                          Text(
                            '₹ ${formatPrice(product.price * quantity)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const Divider(),

                  const SizedBox(height: 12),

                  // Item Total
                  _priceRow('Item Total', '₹ ${formatPrice(totalAmount)}'),

                  const SizedBox(height: 12),

                  // Delivery Charges
                  _priceRow(
                    'Delivery Charges',
                    'Free',
                    valueColor: const Color(0xFF0BAA59),
                  ),

                  const SizedBox(height: 16),

                  // Total Amount
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF5FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _priceRow(
                      'Total Amount',
                      '₹ ${formatPrice(totalAmount)}',
                      isBold: true,
                      valueColor: const Color(0xFF1677F2),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Continue Shopping
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1677F2),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Continue Shopping',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // View My Orders
            SizedBox(
              height: 54, 
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1677F2),
                  side: const BorderSide(color: Color(0xFF1677F2)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'View My Orders',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(
    String title,
    String value, {
    bool isBold = false,
    Color valueColor = const Color(0xFF526174),
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: isBold ? 17 : 15,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: const Color(0xFF526174),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 18 : 15,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

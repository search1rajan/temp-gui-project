import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:shopping_cart/models/product.dart';
import 'package:shopping_cart/providers/cart_provider.dart';

class ProductDetailsScreen extends StatelessWidget {
  final Product product;

  const ProductDetailsScreen({super.key, required this.product});

  String formatPrice(num price) {
    return NumberFormat('#,##,##0', 'en_IN').format(price);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Product Details',
          style: TextStyle(
            color: Color(0xFF102A56),
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF102A56)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context.read<CartProvider>().changeTab(2);
                  },
                  icon: const Icon(Icons.shopping_cart_outlined),
                ),
                if (cart.totalItems > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${cart.totalItems}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PRODUCT IMAGE
            Container(
              width: double.infinity,
              height: 300,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Image.network(
                product.imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 70,
                      color: Colors.blueGrey,
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // PRODUCT NAME
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF102A56),
              ),
            ),

            const SizedBox(height: 12),

            // RATING
            const Row(
              children: [
                Icon(Icons.star, color: Colors.amber, size: 23),
                SizedBox(width: 6),
                Text(
                  '4.5',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(width: 8),
                Text(
                  '(Customer ratings)',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // PRICE
            Text(
              '₹ ${formatPrice(product.price)}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0878F9),
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Inclusive of all taxes',
              style: TextStyle(fontSize: 13, color: Colors.blueGrey),
            ),

            const SizedBox(height: 24),

            // DELIVERY AND SERVICE FEATURES
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5FF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: _ServiceItem(
                      icon: Icons.local_shipping_outlined,
                      title: 'Free Delivery',
                      subtitle: '3–5 days',
                    ),
                  ),
                  Expanded(
                    child: _ServiceItem(
                      icon: Icons.verified_user_outlined,
                      title: 'Secure Payment',
                      subtitle: '100% Safe',
                    ),
                  ),
                  Expanded(
                    child: _ServiceItem(
                      icon: Icons.sync,
                      title: 'Easy Returns',
                      subtitle: '7 Days',
                    ),
                  ),
                  Expanded(
                    child: _ServiceItem(
                      icon: Icons.headset_mic_outlined,
                      title: '24/7 Support',
                      subtitle: 'Help',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // KEY FEATURES
            const Text(
              'Key Features',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF102A56),
              ),
            ),

            const SizedBox(height: 16),

            _FeatureRow(text: '${product.name} product'),
            const _FeatureRow(text: 'Quality-focused product selection'),
            const _FeatureRow(text: 'Secure shopping experience'),
            const _FeatureRow(text: 'Convenient home delivery'),

            const SizedBox(height: 28),

            // PRODUCT INFORMATION
            const Text(
              'Product Information',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF102A56),
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE1EAF5)),
              ),
              child: Column(
                children: [
                  _InfoRow(title: 'Product', value: product.name),
                  const Divider(height: 24),
                  _InfoRow(title: 'Product ID', value: product.id.toString()),
                  const Divider(height: 24),
                  _InfoRow(
                    title: 'Price',
                    value: '₹ ${formatPrice(product.price)}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // BOTTOM ADD TO CART BAR
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 12,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Price',
                      style: TextStyle(color: Colors.blueGrey, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹ ${formatPrice(product.price)}',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0878F9),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.read<CartProvider>().addToCart(product);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${product.name} added to cart'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    icon: const Icon(Icons.shopping_cart_outlined, size: 21),
                    label: const Text(
                      'Add to Cart',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0878F9),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ServiceItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF0878F9), size: 25),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Color(0xFF102A56),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: Colors.blueGrey),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String text;

  const _FeatureRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF0878F9), size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Color(0xFF243653)),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String title;
  final String value;

  const _InfoRow({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 14),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Color(0xFF102A56),
            ),
          ),
        ),
      ],
    );
  }
}

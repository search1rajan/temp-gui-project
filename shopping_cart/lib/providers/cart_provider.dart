import 'package:flutter/material.dart';
import 'package:shopping_cart/models/product.dart';

class CartProvider extends ChangeNotifier {
  int selectedIndex = 0;

  // Cart mein har product ki sirf ek entry rahegi.
  final List<Product> cartItems = [];

  // Product ID ke according quantity store hogi.
  final Map<int, int> quantities = {};

  void changeTab(int index) {
    selectedIndex = index;
    notifyListeners();
  }

  // Product ko cart mein add karo.
  void addToCart(Product product) {
    if (quantities.containsKey(product.id)) {
      // Product pehle se hai to sirf quantity badhao.
      quantities[product.id] = quantities[product.id]! + 1;
    } else {
      // Naya product hai to cart mein add karo.
      cartItems.add(product);
      quantities[product.id] = 1;
    }

    notifyListeners();
  }

  // Quantity badhao.
  void increaseQuantity(Product product) {
    if (!quantities.containsKey(product.id)) {
      cartItems.add(product);
      quantities[product.id] = 1;
    } else {
      quantities[product.id] = quantities[product.id]! + 1;
    }

    notifyListeners();
  }

  // Quantity ghatao.
  void decreaseQuantity(Product product) {
    final quantity = quantities[product.id] ?? 0;

    if (quantity > 1) {
      quantities[product.id] = quantity - 1;
      notifyListeners();
    } else if (quantity == 1) {
      removeFromCart(product);
    }
  }

  // Product ko poori tarah remove karo.
  void removeFromCart(Product product) {
    cartItems.removeWhere((item) => item.id == product.id);
    quantities.remove(product.id);

    notifyListeners();
  }

  // Pura cart clear karo.
  void clearCart() {
    cartItems.clear();
    quantities.clear();

    notifyListeners();
  }

  // Badge: sirf unique products ka count.
  int get totalItems {
    return cartItems.length;
  }

  // Cart ki total price.
  double get totalPrice {
    return cartItems.fold(
      0.0,
      (sum, product) => sum + product.price * (quantities[product.id] ?? 1),
    );
  }
}

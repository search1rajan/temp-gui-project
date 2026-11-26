import 'package:cart_state_management/models/product.dart';
import 'package:flutter/material.dart';

class CartProvider extends ChangeNotifier {
  final List<Product> _cartItems = [];

  List<Product> get cartItems => _cartItems;

  int get itemCount => _cartItems.length;

  double get totalprice {
    double total = 0;

    for (var product in _cartItems) {
      total += product.price;
    }

    return total;
  }

  void addtocart(Product product) {
    _cartItems.add(product);
    notifyListeners();
  }

  void removetocart(Product product) {
    _cartItems.remove(product);
    notifyListeners();
  }
}

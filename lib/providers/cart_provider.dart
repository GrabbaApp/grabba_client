import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class CartItem {
  final String id;
  final String productId;
  final String name;
  final double price;
  final String imageUrl;
  int quantity;
  final String? notes;

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.quantity = 1,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'name': name,
        'price': price,
        'imageUrl': imageUrl,
        'quantity': quantity,
        'notes': notes,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: json['id'],
        productId: json['productId'],
        name: json['name'],
        price: json['price'].toDouble(),
        imageUrl: json['imageUrl'],
        quantity: json['quantity'],
        notes: json['notes'],
      );
}

class CartProvider extends ChangeNotifier {
  Map<String, CartItem> _items = {};
  String? _restaurantId;
  String? _restaurantName;
  String? _restaurantType; // 'restaurant' or 'pharmacy'

  Map<String, CartItem> get items => {..._items};
  String? get restaurantId => _restaurantId;
  String? get restaurantName => _restaurantName;
  String? get restaurantType => _restaurantType;

  int get itemCount => _items.length;

  int get totalQuantity {
    int total = 0;
    _items.forEach((key, item) {
      total += item.quantity;
    });
    return total;
  }

  double get subtotal {
    double total = 0.0;
    _items.forEach((key, item) {
      total += item.price * item.quantity;
    });
    return total;
  }

  double get deliveryFee => 5.0; // Can make this dynamic based on restaurant

  double get serviceFee => subtotal * 0.10; // 10% service fee

  double get total => subtotal + deliveryFee + serviceFee;

  Future<void> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final cartData = prefs.getString('cart');
    if (cartData != null) {
      final decoded = json.decode(cartData) as Map<String, dynamic>;
      _restaurantId = decoded['restaurantId'];
      _restaurantName = decoded['restaurantName'];
      _restaurantType = decoded['restaurantType'];
      
      final items = decoded['items'] as Map<String, dynamic>;
      _items = items.map((key, value) => 
        MapEntry(key, CartItem.fromJson(value))
      );
      notifyListeners();
    }
  }

  Future<void> _saveCart() async {
    final prefs = await SharedPreferences.getInstance();
    final cartData = {
      'restaurantId': _restaurantId,
      'restaurantName': _restaurantName,
      'restaurantType': _restaurantType,
      'items': _items.map((key, value) => MapEntry(key, value.toJson())),
    };
    await prefs.setString('cart', json.encode(cartData));
  }

  void addItem(
    String productId,
    String name,
    double price,
    String imageUrl,
    String currentRestaurantId,
    String currentRestaurantName,
    String currentRestaurantType,
  ) {
    // Check if cart has items from different restaurant
    if (_restaurantId != null && _restaurantId != currentRestaurantId) {
      throw Exception('Cart has items from $_restaurantName. Clear cart first.');
    }

    if (_items.containsKey(productId)) {
      // Increase quantity
      _items.update(
        productId,
        (existing) => CartItem(
          id: existing.id,
          productId: existing.productId,
          name: existing.name,
          price: existing.price,
          imageUrl: existing.imageUrl,
          quantity: existing.quantity + 1,
          notes: existing.notes,
        ),
      );
    } else {
      // Add new item
      _items.putIfAbsent(
        productId,
        () => CartItem(
          id: DateTime.now().toString(),
          productId: productId,
          name: name,
          price: price,
          imageUrl: imageUrl,
          quantity: 1,
        ),
      );
    }

    _restaurantId = currentRestaurantId;
    _restaurantName = currentRestaurantName;
    _restaurantType = currentRestaurantType;
    
    _saveCart();
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.remove(productId);
    
    if (_items.isEmpty) {
      _restaurantId = null;
      _restaurantName = null;
      _restaurantType = null;
    }
    
    _saveCart();
    notifyListeners();
  }

  void updateQuantity(String productId, int quantity) {
    if (!_items.containsKey(productId)) return;

    if (quantity <= 0) {
      removeItem(productId);
      return;
    }

    _items.update(
      productId,
      (existing) => CartItem(
        id: existing.id,
        productId: existing.productId,
        name: existing.name,
        price: existing.price,
        imageUrl: existing.imageUrl,
        quantity: quantity,
        notes: existing.notes,
      ),
    );
    
    _saveCart();
    notifyListeners();
  }

  void clear() {
    _items = {};
    _restaurantId = null;
    _restaurantName = null;
    _restaurantType = null;
    
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('cart');
    });
    
    notifyListeners();
  }

  List<Map<String, dynamic>> getOrderItems() {
    return _items.values.map((item) => {
      'product_id': item.productId,
      'name': item.name,
      'quantity': item.quantity,
      'price': item.price,
      'notes': item.notes,
    }).toList();
  }
}
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const baseUrl = "http://68.183.75.41:8000";

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }

  Future<http.Response> login(String email, String password) async {
  final res = await http.post(
    Uri.parse("$baseUrl/token"),  // ✅ Correct endpoint
    headers: {"Content-Type": "application/x-www-form-urlencoded"},  // ✅ Correct format
    body: {
      "username": email,  // ✅ OAuth2 format
      "password": password,
    },
  );
  return res;
}



//  Future<http.Response> login(String email, String password) async {
//   final res = await http.post(
//     Uri.parse("$baseUrl/token"),  // ✅ Changed from /login to /token
//     headers: {"Content-Type": "application/x-www-form-urlencoded"},  // ✅ Changed content type
//     body: {  // ✅ Changed to form data format
//       "username": email,  // ✅ OAuth2 uses "username" not "email"
//       "password": password,
//     },
//   );

//   return res;
// }

// Get headers with auth
Future<Map<String, String>> _getHeaders() async {
  final token = await getToken();
  print("Using token: $token"); // Debug log
  return {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };
}

Future<List<dynamic>> getProducts(int restaurantId) async {
  final res = await http.get(Uri.parse("$baseUrl/restaurants/$restaurantId/products"));

  final data = jsonDecode(res.body);

  if (data is List) {
    return data;
  } else {
    return []; // fallback
  }
}

  Future<Map<String, dynamic>> uploadOrderPrescription(String orderId, File file) async {
    final token = await getToken();
    var req = http.MultipartRequest(
        "POST", Uri.parse("$baseUrl/orders/$orderId/prescription"));

    req.headers["Authorization"] = "Bearer $token";
    req.files.add(await http.MultipartFile.fromPath("file", file.path));

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 201) {
      return jsonDecode(res.body);
    }
    throw Exception('Failed to upload prescription: ${res.body}');
  }


Future<Map<String, dynamic>> submitRating(int orderId, double rating) async {
  final token = await getToken();
  final res = await http.post(
    Uri.parse("$baseUrl/ratings"),
    headers: {
      "Authorization": "Bearer $token",
      "Content-Type": "application/json"
    },
    body: jsonEncode({
      "order_id": orderId,
      "rating": rating,
    }),
  );

  final data = jsonDecode(res.body);

  if (data is Map<String, dynamic>) {
    return data;
  } else {
    return {};
  }
}

 Future<Map<String, dynamic>?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register/customer'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'role': 'customer',
        }),
      );
 
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Register error: $e');
      return null;
    }
  }


 // ============================================
  // RESTAURANTS
  // ============================================

  // Future<List<dynamic>> getRestaurants() async {
  //   try {
  //     final response = await http.get(
  //       Uri.parse('$baseUrl/restaurants'),
  //       headers: await _getHeaders(),
  //     );

  //     if (response.statusCode == 200) {
  //       return json.decode(response.body);
  //     }
  //     return [];
  //   } catch (e) {
  //     print('Get restaurants error: $e');
  //     return [];
  //   }
  // }
  Future<Position?> _getCurrentPosition() async {
  try {
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  } catch (e) {
    print("Error getting position: $e");
    return null;
  }
}
  Future<List<dynamic>> getRestaurants() async {
  try {
    // Get user's current location
    final position = await _getCurrentPosition();
    
    String url = '$baseUrl/restaurants';
    
    // Add location parameters if available
    if (position != null) {
      url += '?user_latitude=${position.latitude}&user_longitude=${position.longitude}';
      print("📍 Fetching restaurants near: ${position.latitude}, ${position.longitude}");
    }
    
    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final List<dynamic> restaurants = jsonDecode(response.body);
      print("✅ Fetched ${restaurants.length} restaurants");
      return restaurants;
    } else {
      throw Exception('Failed to load restaurants');
    }
  } catch (e) {
    print('Error fetching restaurants: $e');
    return [];
  }
}

  Future<List<dynamic>> getRestaurantProducts(String restaurantId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/restaurant/$restaurantId'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return [];
    } catch (e) {
      print('Get products error: $e');
      return [];
    }
  }

  // ============================================
  // PHARMACIES
  // ============================================

  Future<List<dynamic>> getPharmacies() async {
  try {
    // Get user's current location
    final position = await _getCurrentPosition();
    
    String url = '$baseUrl/pharmacies';
    
    // Add location parameters if available
    if (position != null) {
      url += '?user_latitude=${position.latitude}&user_longitude=${position.longitude}';
      print("📍 Fetching pharmacies near: ${position.latitude}, ${position.longitude}");
    }
    
    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final List<dynamic> pharmacies = jsonDecode(response.body);
      print("✅ Fetched ${pharmacies.length} pharmacies");
      return pharmacies;
    } else {
      throw Exception('Failed to load pharmacies');
    }
  } catch (e) {
    print('Error fetching pharmacies: $e');
    return [];
  }
}

  // Future<List<dynamic>> getPharmacies() async {
  //   try {
  //     final response = await http.get(
  //       Uri.parse('$baseUrl/pharmacies'),
  //       headers: await _getHeaders(),
  //     );

  //     if (response.statusCode == 200) {
  //       return json.decode(response.body);
  //     }
  //     return [];
  //   } catch (e) {
  //     print('Get pharmacies error: $e');
  //     return [];
  //   }
  // }

  Future<List<dynamic>> getPharmacyProducts(String pharmacyId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/pharmacy/$pharmacyId'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return [];
    } catch (e) {
      print('Get products error: $e');
      return [];
    }
  }

  // ============================================
  // BANNERS
  // ============================================

  Future<List<dynamic>> getActiveBanners(String vendorType) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/banners/active?vendor_type=$vendorType'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['banners'] ?? [];
      }
      return [];
    } catch (e) {
      print('Get active banners error: $e');
      return [];
    }
  }

  // ============================================
  // ORDERS
  // ============================================

 Future<Map<String, dynamic>> createOrder({
  required String? restaurantId,
  required String? pharmacyId,
  required List<Map<String, dynamic>> items,
  required String deliveryAddress,
  required double totalAmount,
  required double deliveryFee,
  String paymentMethod = 'cash',
  double? deliveryLatitude,  // ✅ Add this
  double? deliveryLongitude, // ✅ Add this
}) async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('user_id');
  
  if (userId == null) {
    throw Exception('User not logged in');
  }

  print("📦 Creating order:");
  print("  - User ID: $userId");
  print("  - Restaurant: $restaurantId");
  print("  - Pharmacy: $pharmacyId");
  print("  - Total: \$$totalAmount");
  print("  - Location: $deliveryLatitude, $deliveryLongitude"); // ✅ Add this

  final response = await http.post(
    Uri.parse('$baseUrl/orders'),
    headers: await _getHeaders(),
    body: jsonEncode({
      'customer_id': userId,
      'restaurant_id': restaurantId,
      'pharmacy_id': pharmacyId,
      'items': jsonEncode(items),
      'delivery_address': deliveryAddress,
      'total_amount': totalAmount,
      'delivery_fee': deliveryFee,
      'payment_method': paymentMethod,
      if (deliveryLatitude != null) 'delivery_latitude': deliveryLatitude,   // ✅ Add this
      if (deliveryLongitude != null) 'delivery_longitude': deliveryLongitude, // ✅ Add this
    }),
  );

  print("📥 Order response: ${response.statusCode}");
  
  if (response.statusCode == 200) {
    print("✅ Order created successfully");
    return jsonDecode(response.body);
  } else {
    print("❌ Order failed: ${response.body}");
    throw Exception('Failed to create order: ${response.body}');
  }
}

   Future<List<dynamic>> getMyOrders() async {
    try {
      final headers = await _getHeaders();
      
      print("📦 Fetching my orders from: $baseUrl/orders/my");
      print("Headers: $headers");
      
      final response = await http.get(
        Uri.parse('$baseUrl/orders/my'),
        headers: headers,
      );

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      if (response.statusCode == 200) {
        final List<dynamic> orders = jsonDecode(response.body);
        print("✅ Got ${orders.length} orders");
        return orders;
      } else {
        print("❌ Failed to load orders: ${response.statusCode}");
        throw Exception('Failed to load orders: ${response.statusCode}');
      }
    } catch (e) {
      print("❌ Error fetching orders: $e");
      throw Exception('Error fetching orders: $e');
    }
  }

Future<Map<String, dynamic>> trackOrder(String orderId) async {
  try {
    final headers = await _getHeaders();
    
    final response = await http.get(
      Uri.parse('$baseUrl/orders/track/$orderId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to track order');
    }
  } catch (e) {
    throw Exception('Error tracking order: $e');
  }
}

  // Future<Map<String, dynamic>?> getOrderDetails(String orderId) async {
  //   try {
  //     final response = await http.get(
  //       Uri.parse('$baseUrl/orders/$orderId'),
  //       headers: await _getHeaders(),
  //     );

  //     if (response.statusCode == 200) {
  //       return json.decode(response.body);
  //     }
  //     return null;
  //   } catch (e) {
  //     print('Get order details error: $e');
  //     return null;
  //   }
  // }


Future<Map<String, dynamic>> initiatePayment({
    required String orderId,
    required String paymentMethod, // ecocash, onemoney, telecash
    required String phone,
  }) async {
    try {
      final headers = await _getHeaders();
      
      print("💳 Initiating payment:");
      print("  Order: $orderId");
      print("  Method: $paymentMethod");
      print("  Phone: $phone");

      final response = await http.post(
        Uri.parse('$baseUrl/payments/initiate'),
        headers: headers,
        body: jsonEncode({
          'order_id': orderId,
          'payment_method': paymentMethod,
          'phone': phone,
        }),
      );

      print("Response: ${response.statusCode}");
      print("Body: ${response.body}");

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to initiate payment: ${response.body}');
      }
    } catch (e) {
      print("❌ Payment initiation error: $e");
      throw Exception('Error initiating payment: $e');
    }
  }

  /// Check payment status
  Future<Map<String, dynamic>> checkPaymentStatus(String transactionId) async {
    try {
      final headers = await _getHeaders();
      
      print("🔍 Checking payment status: $transactionId");

      final response = await http.get(
        Uri.parse('$baseUrl/payments/status/$transactionId'),
        headers: headers,
      );

      print("Response: ${response.statusCode}");

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to check payment status');
      }
    } catch (e) {
      print("❌ Status check error: $e");
      throw Exception('Error checking status: $e');
    }
  }

  /// Get default payment method
  Future<String> getDefaultPaymentMethod() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('default_payment_method') ?? 'cash';
  }

  /// Set default payment method
  Future<void> setDefaultPaymentMethod(String method) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_payment_method', method);
  }

   Future<Map<String, dynamic>?> getOrderDetails(String orderId) async {
    try {
      final headers = await _getHeaders();
      
      final response = await http.get(
        Uri.parse('$baseUrl/orders/$orderId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("❌ Failed to get order: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("❌ Error getting order: $e");
      return null;
    }
  }

  /// Poll order status with callback
  StreamController<Map<String, dynamic>>? _orderStatusController;
  Timer? _orderPollingTimer;

  Stream<Map<String, dynamic>> pollOrderStatus(String orderId, {int intervalSeconds = 5}) {
    // Cancel any existing polling
    stopOrderPolling();

    _orderStatusController = StreamController<Map<String, dynamic>>.broadcast();

    // Start polling
    _orderPollingTimer = Timer.periodic(
      Duration(seconds: intervalSeconds),
      (timer) async {
        try {
          final order = await getOrderDetails(orderId);
          if (order != null && !_orderStatusController!.isClosed) {
            _orderStatusController!.add(order);
          }
        } catch (e) {
          print("Polling error: $e");
        }
      },
    );

    // Also fetch immediately
    getOrderDetails(orderId).then((order) {
      if (order != null && !_orderStatusController!.isClosed) {
        _orderStatusController!.add(order);
      }
    });

    return _orderStatusController!.stream;
  }

  /// Stop polling
  void stopOrderPolling() {
    _orderPollingTimer?.cancel();
    _orderPollingTimer = null;
    if (_orderStatusController != null && !_orderStatusController!.isClosed) {
      _orderStatusController!.close();
      _orderStatusController = null;
    }
  }


}
import 'dart:convert';

import 'package:flutter/material.dart';
import '../api/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  bool isLoggedIn = false;

  Future<void> checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    isLoggedIn = token != null && token.isNotEmpty;
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("token");
    isLoggedIn = false;
    notifyListeners();
  }

//   Future<bool> login(String email, String password) async {
//   final api = ApiService();
//   final res = await api.login(email, password);

//   print("Login response status: ${res.statusCode}");
//   print("Login response body: ${res.body}");

//   if (res.statusCode == 200) {
//     final data = jsonDecode(res.body);

//     final prefs = await SharedPreferences.getInstance();
    
//     // ✅ Store token
//     await prefs.setString("token", data["access_token"]);
    
//     // ✅ Store user data
//     await prefs.setString("user_id", data["user"]["id"]);
//     await prefs.setString("user_email", data["user"]["email"]);
//     await prefs.setString("user_name", data["user"]["name"]);
//     await prefs.setString("user_role", data["user"]["role"]);
    
//     print("✅ Stored user data:");
//     print("  - User ID: ${data["user"]["id"]}");
//     print("  - Email: ${data["user"]["email"]}");
//     print("  - Role: ${data["user"]["role"]}");

//     isLoggedIn = true;
//     notifyListeners();

//     return true;
//   } else {
//     isLoggedIn = false;
//     return false;
//   }
// }


Future<bool> login(String email, String password) async {
  final api = ApiService();
  final res = await api.login(email, password);
  
  print("📥 Login response status: ${res.statusCode}");
  print("📥 Login response body: ${res.body}");
  
  if (res.statusCode == 200) {
    final data = jsonDecode(res.body);
    final prefs = await SharedPreferences.getInstance();
    
    // ✅ Store main app token
    await prefs.setString("token", data["access_token"]);
    
    // ✅ Store user data
    await prefs.setString("user_id", data["user"]["id"]);
    await prefs.setString("user_email", data["user"]["email"]);
    await prefs.setString("user_name", data["user"]["name"]);
    await prefs.setString("user_role", data["user"]["role"]);
    
    print("✅ Stored user data:");
    print("  - User ID: ${data["user"]["id"]}");
    print("  - Email: ${data["user"]["email"]}");
    print("  - Role: ${data["user"]["role"]}");
    
    // ✅ Store wallet tokens (NEW!)
    final hasWallet = data["has_wallet"] ?? false;
    await prefs.setBool("has_wallet", hasWallet);
    
    if (hasWallet && data["wallet_access_token"] != null) {
      await prefs.setString("wallet_token", data["wallet_access_token"]);
      await prefs.setString("wallet_refresh_token", data["wallet_refresh_token"] ?? "");
      await prefs.setString("wallet_role", data["wallet_role"] ?? "user");
      
      print("✅ Stored wallet tokens:");
      print("  - Has Wallet: true");
      print("  - Wallet Role: ${data["wallet_role"]}");
      print("  - Token (first 30): ${data["wallet_access_token"].substring(0, 30)}...");
    } else {
      print("⚠️ No wallet tokens available");
      print("  - has_wallet: $hasWallet");
      print("  - wallet_access_token present: ${data["wallet_access_token"] != null}");
    }
    
    isLoggedIn = true;
    notifyListeners();
    return true;
  } else {
    print("❌ Login failed with status: ${res.statusCode}");
    isLoggedIn = false;
    return false;
  }
}

// In auth_provider.dart or api_service.dart
Future<String?> getUserId() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString("user_id");
}

Future<String?> getUserEmail() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString("user_email");
}

Future<String?> getUserRole() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString("user_role");
}
  // Future<bool> login(String email, String password) async {
  //   final api = ApiService();
  //   final res = await api.login(email, password);

  //   print("Login response status: ${res.statusCode}"); // Debug log
  //   print("Login response body: ${res.body}"); // Debug log

  //   if (res.statusCode == 200) {
  //     final data = jsonDecode(res.body);

  //     final prefs = await SharedPreferences.getInstance();
  //     await prefs.setString("token", data["access_token"]);

  //     isLoggedIn = true;
  //     notifyListeners();

  //     return true;
  //   } else {
  //     isLoggedIn = false;
  //     return false;
  //   }
  // }
}

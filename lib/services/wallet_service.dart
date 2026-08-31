// ============================================================================
// FLUTTER WALLET SERVICE
// Add this to both Customer App and Driver App
// lib/services/wallet_service.dart
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WalletService {
  // Use your Grabba API base URL (not the wallet API directly)
  static const String baseUrl = "http://68.183.75.41:8000";
  
  /// Get stored wallet token
  Future<String?> _getWalletToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('wallet_token');
  }
  
  /// Store wallet token
  Future<void> _storeWalletToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wallet_token', token);
  }
  
  /// Store wallet refresh token
  Future<void> _storeWalletRefreshToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wallet_refresh_token', token);
  }
  
  // ==========================================================================
  // AUTHENTICATION
  // ==========================================================================
  
  /// Login to wallet (call after main app login)
  Future<Map<String, dynamic>?> loginWallet(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/wallet/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Store tokens
        await _storeWalletToken(data['wallet_access_token']);
        await _storeWalletRefreshToken(data['wallet_refresh_token']);
        
        print('✅ Wallet login successful');
        return data;
      } else {
        print('❌ Wallet login failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Wallet login error: $e');
      return null;
    }
  }
  
  // ==========================================================================
  // WALLET OPERATIONS
  // ==========================================================================
  
  /// Get wallet balance and summary
  Future<Map<String, dynamic>?> getBalance() async {
    try {
      final walletToken = await _getWalletToken();
      if (walletToken == null) {
        print('❌ No wallet token found');
        return null;
      }
      
      final response = await http.get(
        Uri.parse('$baseUrl/wallet/balance?wallet_token=$walletToken'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      } else {
        print('❌ Get balance failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Get balance error: $e');
      return null;
    }
  }
  
  /// Top up wallet
  // Future<Map<String, dynamic>?> topUpWallet({
  //   required double amount,
  //   String walletType = 'user',
  // }) async {
  //   try {
  //     final walletToken = await _getWalletToken();
  //     if (walletToken == null) return null;
      
  //     final response = await http.post(
  //       Uri.parse('$baseUrl/wallet/topup'),
  //       headers: {'Content-Type': 'application/json'},
  //       body: jsonEncode({
  //         'wallet_token': walletToken,
  //         'amount': amount,
  //         'wallet_type': walletType,
  //       }),
  //     );

  //     print('Top-up request sent: \$$amount to $walletType wallet');

  //     print('Top-up response status: ${response.statusCode}');
  //     print('Top-up response body: ${response.body}');
      
  //     if (response.statusCode == 200) {
  //       print('✅ Wallet topped up: \$$amount');
  //       return jsonDecode(response.body);
  //     } else {
  //       print('❌ Top-up failed: ${response.body}');
  //       return null;
  //     }
  //   } catch (e) {
  //     print('❌ Top-up error: $e');
  //     return null;
  //   }
  // }

  /// Top up wallet
  Future<Map<String, dynamic>?> topUpWallet({
    required double amount,
    String walletType = 'user',
  }) async {
    try {
      final walletToken = await _getWalletToken();
      if (walletToken == null) {
        print('❌ No wallet token found');
        return {
          'success': false,
          'error': 'no_token',
          'message': 'Please login to your wallet'
        };
      }
      
      print('💰 Top-up request:');
      print('   Amount: \$$amount');
      print('   Type: $walletType');
      print('   Token: ${walletToken.substring(0, 20)}...');
      
      final response = await http.post(
        Uri.parse('$baseUrl/wallet/topup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'wallet_token': walletToken,
          'amount': amount,
          'wallet_type': walletType,
        }),
      ).timeout(Duration(seconds: 30));
      
      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          print('✅ Top-up successful');
          return data;
        } else {
          print('❌ Top-up failed: ${data['message']}');
          return {
            'success': false,
            'error': 'api_error',
            'message': data['message'] ?? 'Top-up failed'
          };
        }
      } else if (response.statusCode == 400) {
        final error = jsonDecode(response.body);
        print('❌ Bad request: ${error['detail']}');
        return {
          'success': false,
          'error': 'bad_request',
          'message': error['detail'] ?? 'Invalid request'
        };
      } else if (response.statusCode == 401) {
        print('❌ Unauthorized - token may be expired');
        return {
          'success': false,
          'error': 'unauthorized',
          'message': 'Session expired. Please login again.'
        };
      } else {
        print('❌ Top-up failed: ${response.statusCode}');
        return {
          'success': false,
          'error': 'server_error',
          'message': 'Server error: ${response.statusCode}'
        };
      }
    } on TimeoutException {
      print('❌ Request timeout');
      return {
        'success': false,
        'error': 'timeout',
        'message': 'Request timed out. Please check your connection.'
      };
    } catch (e) {
      print('❌ Top-up error: $e');
      return {
        'success': false,
        'error': 'exception',
        'message': 'Error: ${e.toString()}'
      };
    }
  }
  
  /// Get transaction history
  /// Get transaction history (unified - includes payments and top-ups)
Future<Map<String, dynamic>?> getTransactions({
  int page = 1,
  int pageSize = 20,
}) async {
  try {
    final walletToken = await _getWalletToken();
    if (walletToken == null) {
      print('❌ No wallet token found');
      return null;
    }
    
    print('🔍 Fetching unified transactions (Wallet API v1.1.0)...');
    print('   Page: $page');
    print('   Page size: $pageSize');
    
    final response = await http.get(
      Uri.parse('$baseUrl/wallet/transactions?wallet_token=$walletToken&page=$page&page_size=$pageSize'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(Duration(seconds: 10));
    
    print('📥 Transactions response: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      final transactions = data['transactions'] as List?;
      print('✅ Fetched ${transactions?.length ?? 0} transactions');
      
      // Log sources breakdown
      if (transactions != null && transactions.isNotEmpty) {
        final sources = <String, int>{};
        for (var t in transactions) {
          final source = t['source'] ?? 'unknown';
          sources[source] = (sources[source] ?? 0) + 1;
        }
        print('   Sources breakdown: $sources');
      }
      
      return data;
    } else if (response.statusCode == 401) {
      print('❌ Unauthorized - token may be expired');
      return null;
    } else {
      print('❌ Get transactions failed: ${response.statusCode}');
      print('   Response: ${response.body}');
      return null;
    }
  } on TimeoutException {
    print('❌ Transactions request timeout');
    return null;
  } catch (e) {
    print('❌ Get transactions error: $e');
    return null;
  }
}
  
  /// Withdraw funds
  Future<Map<String, dynamic>?> withdrawFunds({
    required double amount,
    required String speed, // instant, daily, weekly
    required String destination, // bank, mobile_money
    required String accountNumber,
  }) async {
    try {
      final walletToken = await _getWalletToken();
      if (walletToken == null) return null;
      
      final response = await http.post(
        Uri.parse('$baseUrl/wallet/withdraw'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'wallet_token': walletToken,
          'amount': amount,
          'speed': speed,
          'destination': destination,
          'account_number': accountNumber,
        }),
      );
      
      if (response.statusCode == 200) {
        print('✅ Withdrawal initiated: \$$amount');
        return jsonDecode(response.body);
      } else {
        print('❌ Withdrawal failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ Withdrawal error: $e');
      return null;
    }
  }
  
  // ==========================================================================
  // ORDER PAYMENT
  // ==========================================================================
  
  /// Pay for order with wallet
  /// /// Pay for order with wallet
Future<Map<String, dynamic>?> payOrderWithWallet({
  required String orderId,
  required String customerId,
  required double amount,
}) async {
  try {
    final walletToken = await _getWalletToken();
    
    if (walletToken == null) {
      print('❌ No wallet token found');
      return {
        'success': false,
        'error': 'no_token',
        'message': 'Please login to your wallet'
      };
    }
    
    print('💰 Initiating wallet payment:');
    print('   Order ID: $orderId');
    print('   Amount: \$$amount');
    
    final response = await http.post(
      Uri.parse('$baseUrl/orders/pay-with-wallet'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'order_id': orderId,
        'customer_id': customerId,
        'wallet_token': walletToken,
        'amount': amount,
      }),
    ).timeout(Duration(seconds: 30));
    
    print('📥 Payment response: ${response.statusCode}');
    print('📥 Response body: ${response.body}');
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      if (data['success'] == true) {
        print('✅ Payment successful');
        
        // ✅ FIX: Convert string/number to double safely
        double? parseBalance(dynamic value) {
          if (value == null) return null;
          if (value is num) return value.toDouble();
          if (value is String) return double.tryParse(value);
          return null;
        }
        
        final previousBalance = parseBalance(data['previous_balance']);
        final newBalance = parseBalance(data['new_balance']);
        final amountPaid = parseBalance(data['amount_paid']);
        
        print('   Transaction ID: ${data['transaction_id']}');
        print('   Previous balance: \$${previousBalance}');
        print('   New balance: \$${newBalance}');
        
        return {
          'success': true,
          'transaction_id': data['transaction_id'],
          'amount_paid': amountPaid ?? amount,
          'previous_balance': previousBalance,
          'new_balance': newBalance,
          'message': 'Payment successful'
        };
      } else {
        // Payment failed
        final error = data['error'] ?? 'payment_failed';
        final message = data['message'] ?? 'Payment processing failed';
        
        print('❌ Payment failed: $error');
        print('   Message: $message');
        
        return {
          'success': false,
          'error': error,
          'message': message,
          'details': data['details']
        };
      }
    } else if (response.statusCode == 400) {
      final error = jsonDecode(response.body);
      print('❌ Bad request: ${error['detail']}');
      
      return {
        'success': false,
        'error': 'bad_request',
        'message': error['detail'] ?? 'Invalid request'
      };
    } else if (response.statusCode == 401) {
      print('❌ Unauthorized - token may be expired');
      
      return {
        'success': false,
        'error': 'unauthorized',
        'message': 'Session expired. Please login again.'
      };
    } else if (response.statusCode == 404) {
      print('❌ Order not found');
      
      return {
        'success': false,
        'error': 'not_found',
        'message': 'Order not found'
      };
    } else {
      print('❌ Payment failed: ${response.statusCode}');
      
      return {
        'success': false,
        'error': 'server_error',
        'message': 'Server error: ${response.statusCode}'
      };
    }
  } on TimeoutException {
    print('❌ Payment request timeout');
    
    return {
      'success': false,
      'error': 'timeout',
      'message': 'Request timed out. Please check your connection and try again.'
    };
  } catch (e) {
    print('❌ Payment error: $e');
    
    return {
      'success': false,
      'error': 'exception',
      'message': 'Error: ${e.toString()}'
    };
  }
}
  
  
  // ==========================================================================
  // DRIVER-SPECIFIC
  // ==========================================================================
  
  /// Get commission wallet health (drivers only)
  Future<Map<String, dynamic>?> getCommissionHealth(String driverId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/drivers/$driverId/commission-health'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('❌ Get commission health error: $e');
      return null;
    }
  }
  
  /// Top up commission wallet (drivers only)
  Future<Map<String, dynamic>?> topUpCommission({
    required String driverId,
    required double amount,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/drivers/$driverId/topup-commission'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'amount': amount}),
      );
      
      if (response.statusCode == 200) {
        print('✅ Commission wallet topped up: \$$amount');
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('❌ Top up commission error: $e');
      return null;
    }
  }
  
  /// Get weekly earnings summary (drivers only)
  Future<Map<String, dynamic>?> getWeeklyEarnings(String driverId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/drivers/$driverId/weekly-earnings'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('❌ Get weekly earnings error: $e');
      return null;
    }
  }
  // Add to wallet_service.dart


/// Poll PayNow status until completion
Future<bool> pollPayNowStatus(String reference, Function(String) onUpdate) async {
  for (int i = 0; i < 24; i++) {
    await Future.delayed(Duration(seconds: 5));
    
    final status = await checkPayNowStatus(reference);
    if (status == null) continue;
    
    onUpdate(status['message'] ?? 'Checking payment...');
    
    if (status['wallet_credited'] == true) {
      return true; // Success
    }
    
    if (status['status'] == 'failed' || status['status'] == 'cancelled') {
      return false; // Failed
    }
    
    // Continue polling
  }
  
  return false; // Timeout
}
// Add these methods to your WalletService class

/// Initiate PayNow mobile money top-up
Future<Map<String, dynamic>?> initiatePayNowTopUp({
  required double amount,
  required String phone,
  required String method,
  required String email,
}) async {
  try {
    final walletToken = await _getWalletToken();
    if (walletToken == null) {
      return {'success': false, 'message': 'No wallet token'};
    }
    
    final response = await http.post(
      Uri.parse('$baseUrl/wallet/topup/paynow/initiate'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'amount': amount,
        'phone': phone,
        'method': method,
        'email': email,
        'wallet_token': walletToken,
      }),
    ).timeout(Duration(seconds: 30));
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  } catch (e) {
    print('❌ PayNow initiate error: $e');
    return null;
  }
}

/// Check PayNow top-up status
Future<Map<String, dynamic>?> checkPayNowStatus(String reference) async {
  try {
    final walletToken = await _getWalletToken();
    if (walletToken == null) return null;
    
    final response = await http.post(
      Uri.parse('$baseUrl/wallet/topup/paynow/status'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'reference': reference,
        'wallet_token': walletToken,
      }),
    ).timeout(Duration(seconds: 10));
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  } catch (e) {
    print('❌ PayNow status error: $e');
    return null;
  }
}
}
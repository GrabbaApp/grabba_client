import 'dart:async';
import 'package:flutter/material.dart';
import 'package:grabba_app/api/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

class OrderMonitorProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final NotificationService _notificationService = NotificationService();
  
  Timer? _monitorTimer;
  final Map<String, String> _orderStatuses = {}; // orderId -> status
  final Set<String> _activeOrders = {}; // Orders being monitored
  bool _isMonitoring = false;

  bool get isMonitoring => _isMonitoring;
  Set<String> get activeOrders => _activeOrders;

  /// Start monitoring orders
  void startMonitoring() {
    if (_isMonitoring) return;
    
    print("🔔 Starting global order monitoring...");
    _isMonitoring = true;
    
    // Initialize notifications
    _notificationService.initialize();
    
    // Load active orders from storage
    _loadActiveOrders();

    cleanupMissingOrders();
    
    // Start polling every 10 seconds
    _monitorTimer = Timer.periodic(
      const Duration(seconds: 10),
      (timer) => _checkAllOrders(),
    );
    
    // Check immediately
    _checkAllOrders();
    
    notifyListeners();
  }

  /// Stop monitoring
  void stopMonitoring() {
    print("🔕 Stopping order monitoring");
    _monitorTimer?.cancel();
    _monitorTimer = null;
    _isMonitoring = false;
    notifyListeners();
  }

  /// Add order to monitoring list
  Future<void> addOrder(String orderId, String initialStatus) async {
    print("➕ Adding order to monitor: $orderId");
    _activeOrders.add(orderId);
    _orderStatuses[orderId] = initialStatus;
    await _saveActiveOrders();
    
    if (!_isMonitoring) {
      startMonitoring();
    }
    
    notifyListeners();
  }

  /// Remove order from monitoring (when delivered/cancelled)
  Future<void> removeOrder(String orderId) async {
    print("➖ Removing order from monitor: $orderId");
    _activeOrders.remove(orderId);
    _orderStatuses.remove(orderId);
    await _saveActiveOrders();
    
    // Stop monitoring if no active orders
    if (_activeOrders.isEmpty) {
      stopMonitoring();
    }
    
    notifyListeners();
  }

  /// Check all active orders for status changes
  Future<void> _checkAllOrders() async {
    if (_activeOrders.isEmpty) return;
    
    print("🔍 Checking ${_activeOrders.length} active orders...");
    
    for (final orderId in _activeOrders.toList()) {
      try {
        final order = await _apiService.getOrderDetails(orderId);
        
        if (order != null) {
          final newStatus = order['status'] ?? 'pending';
          final oldStatus = _orderStatuses[orderId] ?? 'pending';
          
          if (newStatus != oldStatus) {
            print("🔔 Status change detected!");
            print("   Order: $orderId");
            print("   $oldStatus -> $newStatus");
            
            // Update stored status
            _orderStatuses[orderId] = newStatus;
            await _saveActiveOrders();
            
            // Show notification
            _showStatusChangeNotification(order, oldStatus, newStatus);
            
            // Remove from monitoring if delivered or cancelled
            if (newStatus == 'delivered' || newStatus == 'cancelled') {
              await removeOrder(orderId);
            }
          }
        }
      } catch (e) {
        print("❌ Error checking order $orderId: $e");
      }
    }
  }

  /// Show notification for status change
  void _showStatusChangeNotification(
    Map<String, dynamic> order,
    String oldStatus,
    String newStatus,
  ) {
    final orderNumber = order['order_number'] ?? 'N/A';
    final message = _getStatusMessage(newStatus);
    
    // Show push notification
    _notificationService.showOrderStatusNotification(
      orderNumber: orderNumber,
      status: newStatus,
      message: message,
    );
  }

  String _getStatusMessage(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return '📝 Order placed successfully';
      case 'accepted':
        return '✅ Restaurant accepted your order!';
      case 'preparing':
        return '👨‍🍳 Your order is being prepared';
      case 'ready_for_pickup':
        return '📦 Order ready! Looking for a driver...';
      case 'assigned_to_driver':
        return '🚗 Driver assigned to your order!';
      case 'picked_up':
        return '📦 Driver picked up your order!';
      case 'in_transit':
        return '🚗 Driver is on the way!';
      case 'arrived':
        return '📍 Driver has arrived at your location!';
      case 'delivered':
        return '🎉 Your order has been delivered!';
      case 'cancelled':
        return '❌ Your order was cancelled';
      default:
        return 'Order status updated';
    }
  }

  /// Save active orders to storage
  Future<void> _saveActiveOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ordersData = _activeOrders.map((orderId) {
        return '$orderId:${_orderStatuses[orderId] ?? 'pending'}';
      }).toList();
      await prefs.setStringList('active_orders', ordersData);
    } catch (e) {
      print("Error saving active orders: $e");
    }
  }

  /// Load active orders from storage
  Future<void> _loadActiveOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ordersData = prefs.getStringList('active_orders') ?? [];
      
      for (final data in ordersData) {
        final parts = data.split(':');
        if (parts.length == 2) {
          _activeOrders.add(parts[0]);
          _orderStatuses[parts[0]] = parts[1];
        }
      }
      
      print("📋 Loaded ${_activeOrders.length} active orders from storage");
    } catch (e) {
      print("Error loading active orders: $e");
    }
  }


  // Add this method
Future<void> cleanupMissingOrders() async {
  print("🧹 Cleaning up missing orders...");
  
  final ordersToRemove = <String>[];
  
  for (final orderId in _activeOrders.toList()) {
    try {
      final order = await _apiService.getOrderDetails(orderId);
      if (order == null) {
        print("❌ Order $orderId not found - removing from cache");
        ordersToRemove.add(orderId);
      }
    } catch (e) {
      if (e.toString().contains('404')) {
        print("❌ Order $orderId returned 404 - removing from cache");
        ordersToRemove.add(orderId);
      }
    }
  }
  
  // Remove all missing orders
  for (final orderId in ordersToRemove) {
    await removeOrder(orderId);
  }
  
  print("✅ Cleanup complete. Removed ${ordersToRemove.length} missing orders");
}

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }
}
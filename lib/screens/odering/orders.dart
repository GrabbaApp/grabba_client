import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';

import 'package:grabba_app/api/api_service.dart';
import 'package:grabba_app/screens/order_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({Key? key}) : super(key: key);

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final ApiService _apiService = ApiService();
  List<Order> orders = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final ordersData = await _apiService.getMyOrders();
      
      setState(() {
        orders = ordersData.map((data) {
          // Parse items
          List<dynamic> itemsList = [];
          try {
            if (data['items'] is String) {
              itemsList = jsonDecode(data['items']);
            } else if (data['items'] is List) {
              itemsList = data['items'];
            }
          } catch (e) {
            print("Error parsing items: $e");
          }

          // Extract item names
          List<String> itemNames = itemsList
              .map((item) => item['name']?.toString() ?? 'Item')
              .toList();

          // Determine if it's pharmacy or restaurant
          String businessName = 'Unknown';
          String imageUrl = 'https://images.unsplash.com/photo-1576091160399-112ba8d25d1d?w=400';
          
          if (data['pharmacy_id'] != null) {
            businessName = 'Pharmacy Order';
            imageUrl = 'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?w=400';
          } else if (data['restaurant_id'] != null) {
            businessName = 'Restaurant Order';
            imageUrl = 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400';
          }

          // Parse dates
          DateTime placedAt = DateTime.now();
          try {
            if (data['created_at'] != null) {
              placedAt = DateTime.parse(data['created_at']);
            }
          } catch (e) {
            print("Error parsing date: $e");
          }

          // Estimate delivery time (30 minutes from now for active orders)
          DateTime estimatedDelivery = placedAt.add(const Duration(minutes: 30));
          
          // Map backend status to app status
          OrderStatus status = _mapStatus(data['status'] ?? 'pending');

          return Order(
            id: data['order_number'] ?? data['id'] ?? 'N/A',
            restaurantName: businessName,
            items: itemNames.isNotEmpty ? itemNames : ['No items'],
            total: (data['total_amount'] ?? 0).toDouble(),
            status: status,
            placedAt: placedAt,
            estimatedDelivery: estimatedDelivery,
            deliveredAt: status == OrderStatus.delivered ? placedAt.add(const Duration(minutes: 25)) : null,
            imageUrl: imageUrl,
            driverName: status == OrderStatus.delivering ? 'Driver' : null,
            driverPhone: status == OrderStatus.delivering ? '+263 XX XXX XXXX' : null,
            deliveryAddress: data['delivery_address'] ?? '',
            deliveryFee: (data['delivery_fee'] ?? 0).toDouble(),
            rawData: data,
          );
        }).toList();

        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
      print("Error loading orders: $e");
    }
  }

  OrderStatus _mapStatus(String backendStatus) {
    switch (backendStatus.toLowerCase()) {
      case 'pending':
        return OrderStatus.placed;
      case 'confirmed':
        return OrderStatus.preparing;
      case 'preparing':
        return OrderStatus.preparing;
      case 'ready':
        return OrderStatus.ready;
      case 'picked_up':
        return OrderStatus.delivering;
      case 'delivered':
        return OrderStatus.delivered;
      default:
        return OrderStatus.placed;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Orders'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: const Center(child: CircularProgressIndicator(color: Colors.green)),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Orders'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 60, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Error loading orders',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadOrders,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final activeOrders = orders.where((o) => 
      o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled
    ).toList();
    
    final pastOrders = orders.where((o) => 
      o.status == OrderStatus.delivered || o.status == OrderStatus.cancelled
    ).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Orders'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadOrders,
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.green,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green,
            tabs: const [
              Tab(text: 'Active'),
              Tab(text: 'Past Orders'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Active Orders
            activeOrders.isEmpty
                ? _buildEmptyState('No active orders', 'Place an order to track it here')
                : RefreshIndicator(
                    onRefresh: _loadOrders,
                    color: Colors.green,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: activeOrders.length,
                      itemBuilder: (context, index) {
                        return _buildActiveOrderCard(activeOrders[index]);
                      },
                    ),
                  ),
            
            // Past Orders
            pastOrders.isEmpty
                ? _buildEmptyState('No past orders', 'Your completed orders will appear here')
                : RefreshIndicator(
                    onRefresh: _loadOrders,
                    color: Colors.green,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: pastOrders.length,
                      itemBuilder: (context, index) {
                        return _buildPastOrderCard(pastOrders[index]);
                      },
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderCard(Order order) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderTrackingScreen(
              orderId: order.rawData['id']?.toString() ?? order.id,
              orderData: order.rawData,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getStatusColor(order.status).withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      order.imageUrl,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 50,
                          height: 50,
                          color: Colors.grey[300],
                          child: const Icon(Icons.image, color: Colors.white),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.restaurantName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Order #${order.id}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(order.status),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusText(order.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Items
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${order.items.length} items • \$${order.total.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    order.items.join(', '),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  
                  // Estimated time
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 18, color: Colors.green),
                      const SizedBox(width: 8),
                      Text(
                        'Estimated arrival: ${_formatTime(order.estimatedDelivery)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Track Order Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OrderTrackingScreen(
              orderId: order.rawData['id']?.toString() ?? order.id,
              orderData: order.rawData,
            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.location_on, size: 20),
                      label: const Text('Track Order'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPastOrderCard(Order order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              order.imageUrl,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey[300],
                  child: const Icon(Icons.image, color: Colors.white),
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.restaurantName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${order.items.length} items • \$${order.total.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  order.status == OrderStatus.delivered
                      ? 'Delivered ${_formatDateTime(order.deliveredAt!)}'
                      : 'Cancelled',
                  style: TextStyle(
                    fontSize: 12,
                    color: order.status == OrderStatus.delivered
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              // Reorder functionality
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reorder feature coming soon!')),
              );
            },
            child: const Text('Reorder'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return Colors.blue;
      case OrderStatus.preparing:
        return Colors.orange;
      case OrderStatus.ready:
        return Colors.purple;
      case OrderStatus.delivering:
        return Colors.green;
      case OrderStatus.delivered:
        return Colors.grey;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  String _getStatusText(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.delivering:
        return 'On the Way';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _formatDateTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    
    if (diff.inHours < 1) {
      return '${diff.inMinutes} min ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hr ago';
    } else {
      return '${diff.inDays} days ago';
    }
  }
}

// Keep all the rest of the code exactly the same (OrderTrackingScreen, Order class, etc.)
// Just copy from your existing file...

enum OrderStatus {
  placed,
  preparing,
  ready,
  delivering,
  delivered,
  cancelled,
}

class Order {
  String id;
  String restaurantName;
  List<String> items;
  double total;
  OrderStatus status;
  DateTime placedAt;
  DateTime estimatedDelivery;
  DateTime? deliveredAt;
  String imageUrl;
  String? driverName;
  String? driverPhone;
  String deliveryAddress;
  double deliveryFee;
  Map<String, dynamic> rawData;

  Order({
    required this.id,
    required this.restaurantName,
    required this.items,
    required this.total,
    required this.status,
    required this.placedAt,
    required this.estimatedDelivery,
    this.deliveredAt,
    required this.imageUrl,
    this.driverName,
    this.driverPhone,
    required this.deliveryAddress,
    required this.deliveryFee,
    required this.rawData,
  });
}

class TrackingStep {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isCompleted;
  final bool isActive;

  TrackingStep({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isCompleted,
    this.isActive = false,
  });
}
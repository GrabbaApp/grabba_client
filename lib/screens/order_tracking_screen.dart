import 'package:flutter/material.dart';
import 'package:grabba_app/api/api_service.dart';
import 'package:grabba_app/providers/order_monitor_provider.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../services/notification_service.dart';
import 'prescription.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> orderData;

  const OrderTrackingScreen({
    Key? key,
    required this.orderId,
    required this.orderData,
  }) : super(key: key);

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final ApiService _apiService = ApiService();
  final NotificationService _notificationService = NotificationService();
  
  late Map<String, dynamic> _currentOrder;
  String _previousStatus = '';
  StreamSubscription? _statusSubscription;
  bool _isLoading = false;
  bool _prescriptionBannerDismissed = false;

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.orderData;
    _previousStatus = _currentOrder['status'] ?? 'pending';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final monitor = Provider.of<OrderMonitorProvider>(context, listen: false);
      monitor.addOrder(widget.orderId, _currentOrder['status'] ?? 'pending');
    });
    _notificationService.initialize();
    _startStatusPolling();
  }

  void _startStatusPolling() {
    print("🔄 Starting status polling for order: ${widget.orderId}");
    
    _statusSubscription = _apiService.pollOrderStatus(
      widget.orderId,
      intervalSeconds: 10,
    ).listen(
      (updatedOrder) {
        if (!mounted) return;

        final newStatus = updatedOrder['status'] ?? 'pending';
        final oldStatus = _previousStatus;

        print("📊 Status check: $oldStatus -> $newStatus");

        if (newStatus != oldStatus) {
          print("🔔 Status changed! $oldStatus -> $newStatus");
          
          setState(() {
            _currentOrder = updatedOrder;
            _previousStatus = newStatus;
          });

          _handleStatusChange(oldStatus, newStatus);
        } else {
          setState(() {
            _currentOrder = updatedOrder;
          });
        }
      },
      onError: (error) {
        print("❌ Polling error: $error");
      },
    );
  }

  void _handleStatusChange(String oldStatus, String newStatus) {
    final message = _getStatusChangeMessage(newStatus);
    final icon = _getStatusIcon(newStatus);
    final color = _getStatusColor(newStatus);

    NotificationService.showInAppNotification(
      context,
      title: 'Order Updated!',
      message: message,
      icon: icon,
      backgroundColor: color,
    );

    _notificationService.showOrderStatusNotification(
      orderNumber: _currentOrder['order_number'] ?? 'N/A',
      status: newStatus,
      message: message,
    );
  }

  String _getStatusChangeMessage(String status) {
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
        return 'Order status updated to $status';
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.receipt;
      case 'accepted':
        return Icons.check_circle;
      case 'preparing':
        return Icons.restaurant;
      case 'ready_for_pickup':
        return Icons.shopping_bag;
      case 'assigned_to_driver':
        return Icons.person_pin_circle;
      case 'picked_up':
        return Icons.local_shipping;
      case 'in_transit':
        return Icons.directions_car;
      case 'arrived':
        return Icons.location_on;
      case 'delivered':
        return Icons.celebration;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.grey;
      case 'accepted':
      case 'preparing':
        return Colors.blue;
      case 'ready_for_pickup':
        return Colors.orange;
      case 'assigned_to_driver':
      case 'picked_up':
        return Colors.purple;
      case 'in_transit':
        return Colors.deepPurple;
      case 'arrived':
        return Colors.green;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _apiService.stopOrderPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = _currentOrder['status'] ?? 'pending';
    final orderNumber = _currentOrder['order_number'] ?? 'N/A';
    final totalAmount = _currentOrder['total_amount']?.toDouble() ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Tracking'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              setState(() => _isLoading = true);
              final updated = await _apiService.getOrderDetails(widget.orderId);
              if (updated != null && mounted) {
                setState(() {
                  _currentOrder = updated;
                  _isLoading = false;
                });
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Live status indicator
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Live tracking active',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.sensors, color: Colors.green, size: 20),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Order header
                  Text(
                    'Order #$orderNumber',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total: \$${totalAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Status timeline
                  _buildStatusTimeline(status),

                  const SizedBox(height: 30),

                  // Current status card
                  _buildCurrentStatusCard(status),

                  const SizedBox(height: 20),

                  // Prescription banner / status
                  ..._buildPrescriptionSection(),

                  // Order details
                  _buildOrderDetails(),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusTimeline(String currentStatus) {
    // ✅ UPDATED STATUS FLOW
    final statuses = [
      'pending',
      'accepted',
      'preparing',
      'ready_for_pickup',
      'assigned_to_driver',
      'picked_up',
      'in_transit',
      'arrived',
      'delivered'
    ];
    final currentIndex = statuses.indexOf(currentStatus.toLowerCase());

    return Column(
      children: List.generate(statuses.length, (index) {
        final isCompleted = index <= currentIndex;
        final isCurrent = index == currentIndex;
        final statusName = _getStatusDisplayName(statuses[index]);

        return Row(
          children: [
            // Timeline indicator
            Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isCompleted ? Colors.green : Colors.grey.shade300,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCompleted ? Icons.check : Icons.circle,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                if (index < statuses.length - 1)
                  Container(
                    width: 2,
                    height: 40,
                    color: isCompleted ? Colors.green : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 16),
            // Status text
            Expanded(
              child: Text(
                statusName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isCompleted ? Colors.green : Colors.grey,
                ),
              ),
            ),
            if (isCurrent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'NOW',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }

  String _getStatusDisplayName(String status) {
    switch (status) {
      case 'pending':
        return 'Order Placed';
      case 'accepted':
        return 'Order Accepted';
      case 'preparing':
        return 'Preparing Your Order';
      case 'ready_for_pickup':
        return 'Ready for Pickup';
      case 'assigned_to_driver':
        return 'Driver Assigned';
      case 'picked_up':
        return 'Picked Up';
      case 'in_transit':
        return 'Out for Delivery';
      case 'arrived':
        return 'Driver Arrived';
      case 'delivered':
        return 'Delivered';
      default:
        return status;
    }
  }

  Widget _buildCurrentStatusCard(String status) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_getStatusColor(status), _getStatusColor(status).withOpacity(0.7)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(_getStatusIcon(status), color: Colors.white, size: 40),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Current Status',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getStatusChangeMessage(status),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPrescriptionSection() {
    final pharmacyId = _currentOrder['pharmacy_id'];
    if (pharmacyId == null) return [];

    final prescriptionStatus = _currentOrder['prescription_status'] ?? 'none';

    if (prescriptionStatus == 'none') {
      if (_prescriptionBannerDismissed) return [];
      return [
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade100),
          ),
          child: Row(
            children: [
              Icon(Icons.medical_information, color: Colors.blue.shade700),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Need to attach a prescription for this order?',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PrescriptionUploadScreen(orderId: widget.orderId),
                    ),
                  );
                  final updated = await _apiService.getOrderDetails(widget.orderId);
                  if (updated != null && mounted) {
                    setState(() => _currentOrder = updated);
                  }
                },
                child: const Text('Attach'),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() => _prescriptionBannerDismissed = true),
              ),
            ],
          ),
        ),
      ];
    }

    final statusLabel = switch (prescriptionStatus) {
      'pending' => 'Pending review',
      'approved' => 'Approved',
      'declined' => 'Declined — order cancelled',
      _ => prescriptionStatus.toString(),
    };
    final statusColor = switch (prescriptionStatus) {
      'approved' => Colors.green,
      'declined' => Colors.red,
      _ => Colors.orange,
    };

    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.medical_information, color: statusColor),
              const SizedBox(width: 12),
              const Text('Prescription:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Text(statusLabel, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
    ];
  }

  Widget _buildOrderDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Delivery Address', _currentOrder['delivery_address'] ?? 'N/A'),
            _buildDetailRow('Payment Method', _currentOrder['payment_method'] == 'cash' ? 'Cash on Delivery' : 'Card'),
            _buildDetailRow(
              'Order Time',
              _currentOrder['created_at'] ?? 'N/A',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
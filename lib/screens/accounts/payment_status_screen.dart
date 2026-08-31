import 'package:flutter/material.dart';
import 'dart:async';

import 'package:grabba_app/api/api_service.dart';

class PaymentStatusScreen extends StatefulWidget {
  final String orderId;
  final String orderNumber;
  final String? transactionId;
  final String? pollUrl;
  final String status;
  final String method;
  final String message;

  const PaymentStatusScreen({
    Key? key,
    required this.orderId,
    required this.orderNumber,
    this.transactionId,
    this.pollUrl,
    required this.status,
    required this.method,
    required this.message,
  }) : super(key: key);

  @override
  State<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends State<PaymentStatusScreen> {
  final ApiService _apiService = ApiService();
  late String currentStatus;
  Timer? _statusCheckTimer;
  int _checkCount = 0;
  final int _maxChecks = 60; // Check for 2 minutes (60 * 2 seconds)

  @override
  void initState() {
    super.initState();
    currentStatus = widget.status;
    
    if (widget.transactionId != null && currentStatus == 'pending') {
      _startStatusChecking();
    }
  }

  void _startStatusChecking() {
    _statusCheckTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      _checkCount++;
      
      if (_checkCount >= _maxChecks) {
        timer.cancel();
        if (mounted && currentStatus == 'pending') {
          setState(() {
            currentStatus = 'timeout';
          });
        }
        return;
      }

      try {
        final status = await _apiService.checkPaymentStatus(widget.transactionId!);
        
        if (mounted) {
          setState(() {
            currentStatus = status['paid'] == true ? 'paid' : status['status'];
          });

          if (currentStatus == 'paid' || currentStatus == 'failed') {
            timer.cancel();
          }
        }
      } catch (e) {
        print('Error checking status: $e');
      }
    });
  }

  @override
  void dispose() {
    _statusCheckTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (currentStatus == 'paid' || currentStatus == 'success') {
          // Navigate to home/orders
          Navigator.of(context).popUntil((route) => route.isFirst);
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: _getBackgroundColor(),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Status Icon
                  _buildStatusIcon(),
                  
                  const SizedBox(height: 30),

                  // Status Title
                  Text(
                    _getStatusTitle(),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  // Order Number
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Order #${widget.orderNumber}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Message
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          _getStatusMessage(),
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[800],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        
                        if (currentStatus == 'pending') ...[
                          const SizedBox(height: 20),
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(
                            'Checking payment status...',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],

                        if (currentStatus == 'pending' && widget.method != 'Cash on Delivery') ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, 
                                     color: Colors.orange.shade700),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Check your phone for a payment prompt from ${widget.method}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.orange.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Action Buttons
                  _buildActionButtons(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIcon() {
    IconData icon;
    Color color;

    switch (currentStatus) {
      case 'paid':
      case 'success':
        icon = Icons.check_circle;
        color = Colors.white;
        break;
      case 'pending':
        icon = Icons.schedule;
        color = Colors.white;
        break;
      case 'failed':
        icon = Icons.error;
        color = Colors.white;
        break;
      case 'timeout':
        icon = Icons.watch_later;
        color = Colors.white;
        break;
      default:
        icon = Icons.help_outline;
        color = Colors.white;
    }

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 60, color: color),
    );
  }

  Color _getBackgroundColor() {
    switch (currentStatus) {
      case 'paid':
      case 'success':
        return Colors.green.shade600;
      case 'pending':
        return Colors.orange.shade600;
      case 'failed':
        return Colors.red.shade600;
      case 'timeout':
        return Colors.grey.shade600;
      default:
        return Colors.blue.shade600;
    }
  }

  String _getStatusTitle() {
    switch (currentStatus) {
      case 'paid':
      case 'success':
        return 'Payment Successful!';
      case 'pending':
        return 'Processing Payment...';
      case 'failed':
        return 'Payment Failed';
      case 'timeout':
        return 'Payment Timeout';
      default:
        return 'Payment Status';
    }
  }

  String _getStatusMessage() {
    switch (currentStatus) {
      case 'paid':
      case 'success':
        return widget.method == 'Cash on Delivery'
            ? 'Your order has been placed successfully! Pay when your order arrives.'
            : 'Thank you! Your payment was successful. Your order is being prepared.';
      case 'pending':
        return widget.message;
      case 'failed':
        return 'Your payment could not be processed. Please try again or use a different payment method.';
      case 'timeout':
        return 'Payment verification timed out. Your order is on hold. If you completed the payment, it will be confirmed shortly.';
      default:
        return widget.message;
    }
  }

  Widget _buildActionButtons() {
    if (currentStatus == 'paid' || currentStatus == 'success') {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                // TODO: Navigate to orders tab
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.green.shade600,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'View My Orders',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text(
              'Back to Home',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
        ],
      );
    } else if (currentStatus == 'failed' || currentStatus == 'timeout') {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Go back to payment selection
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: currentStatus == 'failed' 
                    ? Colors.red.shade600 
                    : Colors.grey.shade600,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text(
              'Cancel Order',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
        ],
      );
    } else {
      // Pending
      return TextButton(
        onPressed: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        child: const Text(
          'Continue Shopping',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
        ),
      );
    }
  }}
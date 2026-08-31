import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:grabba_app/api/api_service.dart';
import 'package:grabba_app/providers/order_monitor_provider.dart';
import 'package:grabba_app/screens/accounts/payment_selection_screen.dart';
import 'package:grabba_app/services/wallet_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/cart_provider.dart';
import 'order_tracking_screen.dart';
import 'map_location_picker_screen.dart';
import 'prescription.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({Key? key}) : super(key: key);

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  final ApiService _api = ApiService();
  final WalletService _walletService = WalletService();

  String _paymentMethod = 'cash';
  bool _isPlacingOrder = false;
  
  // Location variables
  LatLng? _selectedLocation;
  double? _deliveryLatitude;
  double? _deliveryLongitude;
  
  // Wallet variables
  double _walletBalance = 0.0;
  bool _isLoadingBalance = true;

  @override
  void initState() {
    super.initState();
    _loadWalletBalance();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Load wallet balance
  Future<void> _loadWalletBalance() async {
    setState(() => _isLoadingBalance = true);
    
    try {
      final balanceData = await _walletService.getBalance();
      if (balanceData != null && balanceData['success'] == true) {
        setState(() {
          _walletBalance = double.tryParse(balanceData['balance']?.toString() ?? '0') ?? 0.0;
        });
      }
    } catch (e) {
      print('⚠️ Error loading wallet balance: $e');
    } finally {
      setState(() => _isLoadingBalance = false);
    }
  }

  // Pick location from map
  Future<void> _pickLocationFromMap() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPickerScreen(
          initialLocation: _selectedLocation,
          initialAddress: _addressController.text,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _selectedLocation = result['location'];
        _addressController.text = result['address'];
        _deliveryLatitude = _selectedLocation?.latitude;
        _deliveryLongitude = _selectedLocation?.longitude;
      });

      print("📍 Location selected:");
      print("   Address: ${_addressController.text}");
      print("   Lat: $_deliveryLatitude");
      print("   Lng: $_deliveryLongitude");
    }
  }

  // Show insufficient balance dialog
  void _showInsufficientBalanceDialog(double totalAmount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 8),
            Text('Insufficient Balance'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your wallet balance is insufficient to complete this order.'),
            SizedBox(height: 16),
            _buildAmountRow('Order Total:', totalAmount),
            _buildAmountRow('Your Balance:', _walletBalance),
            Divider(),
            _buildAmountRow(
              'Need to Top Up:',
              totalAmount - _walletBalance,
              color: Colors.red,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to wallet screen for top-up
              Navigator.pushNamed(context, '/wallet');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF28a745),
            ),
            child: Text('Top Up Wallet'),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRow(String label, double amount, {Color? color}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  

  // In your checkout_screen.dart, update the _placeOrder method:

Future<void> _placeOrder() async {
  if (!_formKey.currentState!.validate()) return;

  final cart = Provider.of<CartProvider>(context, listen: false);
  
  if (cart.itemCount == 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cart is empty')),
    );
    return;
  }

  // Validate location
  if (_deliveryLatitude == null || _deliveryLongitude == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please select delivery location from map'),
        backgroundColor: Colors.orange,
      ),
    );
    return;
  }

  // If wallet payment, check balance first
  if (_paymentMethod == 'wallet') {
    if (_walletBalance < cart.total) {
      _showInsufficientBalanceDialog(cart.total);
      return;
    }
  }

  setState(() => _isPlacingOrder = true);

  try {
    print("📦 Creating order...");
    print("💳 Payment method: $_paymentMethod");
    
    // Create order
    final result = await _api.createOrder(
      restaurantId: cart.restaurantType == 'restaurant' ? cart.restaurantId : null,
      pharmacyId: cart.restaurantType == 'pharmacy' ? cart.restaurantId : null,
      items: cart.getOrderItems(),
      deliveryAddress: _addressController.text,
      totalAmount: cart.total,
      deliveryFee: cart.deliveryFee,
      paymentMethod: _paymentMethod == 'wallet' ? 'wallet' : (_paymentMethod == 'cash' ? 'cash' : 'pending'),
      deliveryLatitude: _deliveryLatitude,
      deliveryLongitude: _deliveryLongitude,
    );

    if (!mounted) return;

    if (result != null) {
      final orderId = result['id'];
      final orderNumber = result['order_number'];
      final totalAmount = result['total_amount']?.toDouble() ?? cart.total;
      
      if (orderId == null || orderNumber == null) {
        throw Exception('Invalid order data received');
      }
      
      print("✅ Order created: $orderNumber");

      // Parse items
      if (result['items'] is String) {
        try {
          final itemsString = result['items'] as String;
          final parsedItems = jsonDecode(itemsString);
          result['items'] = parsedItems;
        } catch (e) {
          result['items'] = [];
        }
      }

      // ✅ WALLET PAYMENT PROCESSING
      // 
      // ✅ WALLET PAYMENT PROCESSING (inside _placeOrder method)
if (_paymentMethod == 'wallet') {
  print("💰 Processing wallet payment...");
  
  // Show processing dialog
  if (mounted) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Processing payment...'),
              SizedBox(height: 8),
              Text(
                'Please wait while we deduct \$${totalAmount.toStringAsFixed(2)} from your wallet',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  // Get customer ID
  final prefs = await SharedPreferences.getInstance();
  final customerId = prefs.getString('user_id');
  
  if (customerId == null) {
    if (mounted) Navigator.pop(context); // Close processing dialog
    throw Exception('Customer ID not found');
  }
  
  // Process payment
  try {
    print("🔄 Calling payOrderWithWallet...");
    
    final paymentResult = await _walletService.payOrderWithWallet(
      orderId: orderId,
      customerId: customerId,
      amount: totalAmount,
    );
    
    if (mounted) Navigator.pop(context); // Close processing dialog
    
    print("📥 Payment result received: ${paymentResult != null}");
    
    // Handle payment result
    if (paymentResult == null) {
      throw Exception('Payment processing failed - no response');
    }
    
    if (paymentResult['success'] != true) {
      final error = paymentResult['error'];
      final message = paymentResult['message'];
      
      print('❌ Payment failed: $error');
      
      // Handle specific errors
      if (error == 'insufficient_balance') {
        _showInsufficientBalanceDialog(totalAmount);
        return;
      } else if (error == 'unauthorized') {
        _showSessionExpiredDialog();
        return;
      } else if (error == 'timeout') {
        _showTimeoutDialog();
        return;
      } else {
        _showPaymentErrorDialog(message ?? 'Payment failed. Please try again.');
        return;
      }
    }
    
    // Payment successful!
    print("✅ Wallet payment successful");
    
    // ✅ FIX: Safely extract balance values
    final previousBalance = paymentResult['previous_balance'] as double?;
    final newBalance = paymentResult['new_balance'] as double?;
    final transactionId = paymentResult['transaction_id'] as String?;
    
    print("   Transaction ID: $transactionId");
    print("   Previous balance: \$${previousBalance}");
    print("   New balance: \$${newBalance}");
    
    // Reload wallet balance
    await _loadWalletBalance();
    
    if (mounted) {
      // Show success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '✅ Payment Successful!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('\$${totalAmount.toStringAsFixed(2)} deducted from wallet'),
                    if (newBalance != null)
                      Text('New balance: \$${newBalance.toStringAsFixed(2)}'),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  } catch (e, stackTrace) {
    if (mounted) {
      // Close processing dialog if still open
      Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
    }
    
    print("DEBUG ❌ Order/Payment exception type: ${e.runtimeType}");
    print("DEBUG ❌ Order/Payment exception message: $e");
    print("DEBUG ❌ Stack trace: $stackTrace");
    
    if (mounted) {
      _showPaymentErrorDialog('Payment processing error. Please contact support.');
    }
    
    return;
  }
}

      // Add to order monitor
      print("DEBUG 📋 Adding order to monitor... mounted=$mounted");
      final initialStatus = result['status'] ?? 'pending';
      if (!mounted) return;
      final orderMonitor = Provider.of<OrderMonitorProvider>(context, listen: false);
      await orderMonitor.addOrder(orderId, initialStatus);

      final isPharmacyOrder = cart.restaurantType == 'pharmacy';

      // Clear cart
      print("DEBUG 🧹 Clearing cart... mounted=$mounted");
      cart.clear();

      if (isPharmacyOrder && mounted) {
        await _maybeAttachPrescription(orderId);
      }

      final newBalance = result['new_balance'];
      final transactionId = result['transaction_id'];

      print("DEBUG 🎉 Showing success animation... mounted=$mounted");
      if (mounted) {
        _showPaymentSuccessAnimation(
          amount: totalAmount,
          newBalance: newBalance ?? _walletBalance,
          transactionId: transactionId,
        );
      }

      // Navigate based on payment method
      print("DEBUG 🧭 Navigating... mounted=$mounted paymentMethod=$_paymentMethod");
      if (_paymentMethod == 'mobile_money') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentSelectionScreen(
              orderId: orderId,
              orderNumber: orderNumber,
              totalAmount: totalAmount,
            ),
          ),
        );
      } else {
        // For wallet and cash, go to order tracking
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => OrderTrackingScreen(
              orderId: orderId,
              orderData: result,
            ),
          ),
          (route) => route.isFirst,
        );
      }
    } else {
      throw Exception('Failed to place order - no response received');
    }
  } catch (e, stackTrace) {
    print("DEBUG ❌ Order/Payment exception type: ${e.runtimeType}");
    print("DEBUG ❌ Order/Payment exception message: ${e.toString()}");
    print("DEBUG ❌ Stack trace:\n$stackTrace");

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: ${e.toString()}'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  } finally {
    if (mounted) {
      setState(() => _isPlacingOrder = false);
    }
  }
}

// Add these helper dialogs:

void _showSessionExpiredDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.lock_clock, color: Colors.orange),
          SizedBox(width: 8),
          Text('Session Expired'),
        ],
      ),
      content: Text('Your wallet session has expired. Please log out and log in again to continue.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            // Navigate to login
            Navigator.pushReplacementNamed(context, '/login');
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF28a745),
          ),
          child: Text('Login Again'),
        ),
      ],
    ),
  );
}

void _showPaymentSuccessAnimation({
  required double amount,
  required double newBalance,
  String? transactionId,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Success icon with animation
            TweenAnimationBuilder(
              duration: Duration(milliseconds: 600),
              tween: Tween<double>(begin: 0, end: 1),
              builder: (context, double value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 60,
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 16),
            
            // Title
            Text(
              'Payment Successful!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            
            Text(
              'Your order has been placed',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 20),
            
            // Payment details
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildSuccessRow('Amount Paid', '\$${amount.toStringAsFixed(2)}'),
                  Divider(height: 20),
                  _buildSuccessRow('New Balance', '\$${newBalance.toStringAsFixed(2)}'),
                  if (transactionId != null) ...[
                    Divider(height: 20),
                    _buildSuccessRow(
                      'Transaction ID',
                      transactionId.length > 15 
                        ? '${transactionId.substring(0, 15)}...'
                        : transactionId,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 24),
            
            // Track Order button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close this dialog
                  // The navigation to order tracking will happen in the main flow
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF28a745),
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Track Your Order',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildSuccessRow(String label, String value) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: TextStyle(
          color: Colors.grey.shade700,
          fontSize: 14,
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: Colors.black87,
        ),
      ),
    ],
  );
}


Future<void> _maybeAttachPrescription(String orderId) async {
  final attachNow = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.medical_information, color: const Color(0xFF28a745)),
          SizedBox(width: 8),
          Expanded(child: Text('Attach a prescription?')),
        ],
      ),
      content: Text(
        'If this order needs a prescription, you can attach it now so the pharmacy can review it. '
        'You can also do this later from your order.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Skip'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF28a745),
          ),
          child: Text('Attach Now'),
        ),
      ],
    ),
  );

  if (attachNow == true && mounted) {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrescriptionUploadScreen(orderId: orderId),
      ),
    );
  }
}

void _showTimeoutDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.wifi_off, color: Colors.orange),
          SizedBox(width: 8),
          Text('Connection Timeout'),
        ],
      ),
      content: Text('The payment request timed out. Please check your internet connection and try again.'),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF28a745),
          ),
          child: Text('OK'),
        ),
      ],
    ),
  );
}

void _showPaymentErrorDialog(String message) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.error, color: Colors.red),
          SizedBox(width: 8),
          Text('Payment Failed'),
        ],
      ),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            // Retry payment
            _placeOrder();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF28a745),
          ),
          child: Text('Retry'),
        ),
      ],
    ),
  );
}



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: const Color(0xFF28a745),
      ),
      body: Consumer<CartProvider>(
        builder: (context, cart, child) {
          if (cart.itemCount == 0) {
            return const Center(
              child: Text('Your cart is empty'),
            );
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Order Summary
                _buildOrderSummary(cart),
                const SizedBox(height: 24),

                // Delivery Details
                _buildDeliveryDetails(),
                const SizedBox(height: 24),

                // Payment Method
                _buildPaymentMethod(cart),
                const SizedBox(height: 24),

                // Price Breakdown
                _buildPriceBreakdown(cart),
                const SizedBox(height: 24),

                // Place Order Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isPlacingOrder ? null : _placeOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF28a745),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isPlacingOrder
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _paymentMethod == 'mobile_money'
                                ? 'Continue to Payment'
                                : _paymentMethod == 'wallet'
                                    ? 'Pay \$${cart.total.toStringAsFixed(2)} & Place Order'
                                    : 'Place Order - \$${cart.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderSummary(CartProvider cart) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shopping_bag, color: Color(0xFF28a745)),
                const SizedBox(width: 8),
                Text(
                  'Order from ${cart.restaurantName}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...cart.items.values.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Text(
                        '${item.quantity}x',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item.name),
                      ),
                      Text(
                        '\$${(item.price * item.quantity).toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.location_on, color: Color(0xFF28a745)),
                SizedBox(width: 8),
                Text(
                  'Delivery Details',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Address field with map button
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _addressController,
                    decoration: InputDecoration(
                      labelText: 'Delivery Address',
                      hintText: 'Tap map icon to select',
                      prefixIcon: const Icon(Icons.home),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select delivery address';
                      }
                      return null;
                    },
                    readOnly: true,
                    maxLines: 2,
                  ),
                ),
                const SizedBox(width: 8),
                // Map button
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF28a745),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.map, color: Colors.white),
                    onPressed: _pickLocationFromMap,
                    tooltip: 'Pick from map',
                  ),
                ),
              ],
            ),
            
            // Show coordinates if selected
            if (_deliveryLatitude != null && _deliveryLongitude != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, 
                         color: Colors.green.shade700, 
                         size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Location confirmed: ${_deliveryLatitude!.toStringAsFixed(6)}, ${_deliveryLongitude!.toStringAsFixed(6)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: 'Enter your phone number',
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'Delivery Notes (Optional)',
                hintText: 'e.g., Ring doorbell, Leave at gate',
                prefixIcon: const Icon(Icons.note),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethod(CartProvider cart) {
    final canPayWithWallet = _walletBalance >= cart.total;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.payment, color: Color(0xFF28a745)),
                SizedBox(width: 8),
                Text(
                  'Payment Method',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Grabba Wallet (NEW!)
            _buildPaymentOptionWithBalance(
              value: 'wallet',
              title: 'Grabba Wallet',
              subtitle: canPayWithWallet 
                  ? 'Pay with your wallet balance' 
                  : 'Insufficient balance. Tap to top up.',
              icon: Icons.account_balance_wallet,
              iconColor: const Color(0xFF28a745),
              balance: _walletBalance,
              isLoading: _isLoadingBalance,
              canPay: canPayWithWallet,
            ),
            
            const SizedBox(height: 8),
            
            // Cash on Delivery
            _buildPaymentOption(
              value: 'cash',
              title: 'Cash on Delivery',
              subtitle: 'Pay when your order arrives',
              icon: Icons.money,
              iconColor: Colors.green,
            ),
            
            const SizedBox(height: 8),
            
            // Mobile Money
            _buildPaymentOption(
              value: 'mobile_money',
              title: 'Mobile Money',
              subtitle: 'Ecocash, OneMoney, Telecash',
              icon: Icons.phone_android,
              iconColor: Colors.orange,
            ),
            
            const SizedBox(height: 8),
            
            // Card (Coming Soon)
            _buildPaymentOption(
              value: 'card',
              title: 'Credit/Debit Card',
              subtitle: 'Coming soon',
              icon: Icons.credit_card,
              iconColor: Colors.blue,
              enabled: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOptionWithBalance({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required double balance,
    required bool isLoading,
    required bool canPay,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: _paymentMethod == value ? const Color(0xFF28a745) : Colors.grey.shade300,
          width: _paymentMethod == value ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
        color: !canPay && !isLoading ? Colors.red.shade50 : null,
      ),
      child: RadioListTile<String>(
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // Balance display
            if (isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: canPay ? Colors.green.shade50 : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '\$${balance.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: canPay ? Colors.green.shade900 : Colors.red.shade900,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: !canPay ? Colors.red.shade700 : Colors.grey[600],
              ),
            ),
            if (!canPay && !isLoading)
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/wallet');
                },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Top up wallet →',
                  style: TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
        value: value,
        groupValue: _paymentMethod,
        activeColor: const Color(0xFF28a745),
        onChanged: (newValue) {
          setState(() => _paymentMethod = newValue!);
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    bool enabled = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: _paymentMethod == value ? const Color(0xFF28a745) : Colors.grey.shade300,
          width: _paymentMethod == value ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: RadioListTile<String>(
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: enabled ? Colors.black : Colors.grey,
              ),
            ),
          ],
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 13,
            color: enabled ? Colors.grey[600] : Colors.grey,
          ),
        ),
        value: value,
        groupValue: _paymentMethod,
        activeColor: const Color(0xFF28a745),
        onChanged: enabled
            ? (newValue) {
                setState(() => _paymentMethod = newValue!);
              }
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }

  Widget _buildPriceBreakdown(CartProvider cart) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildPriceRow('Subtotal', cart.subtotal),
            const SizedBox(height: 8),
            _buildPriceRow('Delivery Fee', cart.deliveryFee),
            const SizedBox(height: 8),
            _buildPriceRow('Service Fee', cart.serviceFee),
            const Divider(height: 24),
            _buildPriceRow(
              'Total',
              cart.total,
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, double amount, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          '\$${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? const Color(0xFF28a745) : null,
          ),
        ),
      ],
    );
  }
}
// ============================================================================
// CUSTOMER APP - WALLET SCREEN WITH PAYNOW INTEGRATION
// lib/screens/wallet/wallet_screen.dart
// ============================================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/wallet_service.dart';
import 'package:intl/intl.dart';

class WalletScreen extends StatefulWidget {
  @override
  _WalletScreenState createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final WalletService _walletService = WalletService();
  
  double _balance = 0.0;
  List<dynamic> _transactions = [];
  bool _isLoading = true;
  int _currentPage = 1;
  bool _hasMore = true;
  
  @override
  void initState() {
    super.initState();
    _loadWalletData();
  }
  
  Future<void> _loadWalletData() async {
    setState(() => _isLoading = true);
    
    try {
      // Get balance
      final balanceData = await _walletService.getBalance();
      if (balanceData != null && balanceData['success'] == true) {
        setState(() {
          _balance = double.tryParse(balanceData['balance']?.toString() ?? '0') ?? 0.0;
        });
      }
      
      // Get transactions
      final txData = await _walletService.getTransactions(page: _currentPage);
      if (txData != null && txData['success'] == true) {
        setState(() {
          _transactions = txData['transactions'] ?? [];
          _hasMore = (_transactions.length < (txData['total'] ?? 0));
        });
      }
      
    } catch (e) {
      print('Error loading wallet: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ✅ NEW: TOP-UP OPTIONS DIALOG
  void _showTopUpOptionsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Top Up Wallet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose your top-up method',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            SizedBox(height: 20),
            
            // PayNow (EcoCash/OneMoney)
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.phone_android, color: Colors.orange),
              ),
              title: Text('Mobile Money'),
              subtitle: Text('EcoCash or OneMoney'),
              trailing: Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _showPayNowTopUpDialog();
              },
            ),
            
            SizedBox(height: 8),
            
            // Card/Bank (Coming Soon)
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.credit_card, color: Colors.grey),
              ),
              title: Text('Credit/Debit Card'),
              subtitle: Text('Coming soon'),
              enabled: false,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }

  // ✅ NEW: PAYNOW TOP-UP DIALOG
  void _showPayNowTopUpDialog() {
    final phoneController = TextEditingController();
    final amountController = TextEditingController();
    String selectedMethod = 'ecocash';
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.phone_android, color: Colors.orange),
              SizedBox(width: 8),
              Text('Mobile Money Top-Up'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add money to your wallet using EcoCash or OneMoney',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                SizedBox(height: 20),
                
                // Amount field
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: '\$',
                    hintText: '10.00',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                SizedBox(height: 16),
                
                // Phone field
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    hintText: '077 123 4567',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                SizedBox(height: 16),
                
                // Method selector
                DropdownButtonFormField<String>(
                  value: selectedMethod,
                  decoration: InputDecoration(
                    labelText: 'Payment Method',
                    prefixIcon: Icon(Icons.payment),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'ecocash',
                      child: Row(
                        children: [
                          Icon(Icons.phone_android, color: Colors.orange, size: 20),
                          SizedBox(width: 8),
                          Text('EcoCash'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'onemoney',
                      child: Row(
                        children: [
                          Icon(Icons.phone_android, color: Colors.blue, size: 20),
                          SizedBox(width: 8),
                          Text('OneMoney'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => selectedMethod = value!);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                final phone = phoneController.text.trim();
                
                // Validation
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Please enter a valid amount')),
                  );
                  return;
                }
                
                if (phone.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Please enter your phone number')),
                  );
                  return;
                }
                
                Navigator.pop(context);
                await _processPayNowTopUp(amount, phone, selectedMethod);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ NEW: PROCESS PAYNOW TOP-UP
  Future<void> _processPayNowTopUp(double amount, String phone, String method) async {
    // Show processing dialog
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
              Text('Initiating ${method == 'ecocash' ? 'EcoCash' : 'OneMoney'} payment...'),
            ],
          ),
        ),
      ),
    );
    
    try {
      // Get user email
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('user_email') ?? '';
      
      if (email.isEmpty) {
        if (mounted) Navigator.pop(context);
        _showErrorDialog('User email not found. Please log in again.');
        return;
      }
      
      print('💰 Initiating PayNow top-up:');
      print('   Amount: \$$amount');
      print('   Phone: $phone');
      print('   Method: $method');
      
      // Initiate PayNow
      final result = await _walletService.initiatePayNowTopUp(
        amount: amount,
        phone: phone,
        method: method,
        email: email,
      );
      
      if (mounted) Navigator.pop(context); // Close processing dialog
      
      if (result == null) {
        _showErrorDialog('Failed to initiate payment. Please try again.');
        return;
      }
      
      if (result['success'] != true) {
        _showErrorDialog(result['message'] ?? 'Failed to initiate payment');
        return;
      }
      
      final reference = result['reference'];
      final isDebug = result['debug'] == true;
      final instructions = result['instructions'];
      
      print('✅ PayNow initiated');
      print('   Reference: $reference');
      print('   Debug mode: $isDebug');
      
      if (isDebug) {
        // Debug mode - instant result
        if (result['success'] == true) {
          _showSuccessDialog('Top-up successful! \$$amount added to wallet.');
          await _loadWalletData(); // Refresh balance
        } else {
          _showErrorDialog(result['message'] ?? 'Debug mode: Payment failed');
        }
        return;
      }
      
      // Production mode - show instructions and start polling
      _showInstructionsAndPoll(instructions, reference, amount);
      
    } catch (e) {
      print('❌ PayNow error: $e');
      if (mounted) Navigator.pop(context);
      _showErrorDialog('Error: ${e.toString()}');
    }
  }

  // ✅ NEW: SHOW INSTRUCTIONS AND POLL STATUS
  void _showInstructionsAndPoll(String instructions, String reference, double amount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _PayNowPollingDialog(
        instructions: instructions,
        reference: reference,
        amount: amount,
        walletService: _walletService,
        onSuccess: () {
          _loadWalletData(); // Refresh balance
        },
      ),
    );
  }

  // Helper dialogs
  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Success'),
          ],
        ),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: Text('Great!'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showReLoginDialog() {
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
        content: Text('Your wallet session has expired. Please log out and log in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: Text('Login Again'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Wallet'),
        backgroundColor: Colors.green[700],
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadWalletData,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  // Balance Card
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green[700]!, Colors.green[500]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.3),
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.account_balance_wallet, color: Colors.white70),
                            SizedBox(width: 8),
                            Text(
                              'Available Balance',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text(
                          '\$${_balance.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _showTopUpOptionsDialog, // ✅ CHANGED: Now shows options
                            icon: Icon(Icons.add_circle_outline),
                            label: Text('Top Up Wallet', style: TextStyle(fontSize: 16)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.green[700],
                              padding: EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 24),
                  
                  // Transaction History Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Transaction History',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_transactions.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            // Navigate to full transaction history
                          },
                          child: Text('View All'),
                        ),
                    ],
                  ),
                  
                  SizedBox(height: 12),
                  
                  // Transactions List
                  if (_transactions.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(48),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 64,
                              color: Colors.grey[300],
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No transactions yet',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._transactions.map((tx) => _buildTransactionItem(tx)).toList(),
                ],
              ),
            ),
    );
  }
  
  Widget _buildTransactionItem(Map<String, dynamic> transaction) {
    // Extract fields from v1.1.0 API
    final source = transaction['source'] ?? 'unknown';
    final transactionType = transaction['transaction_type'] ?? 'unknown';
    final grossAmount = transaction['gross_amount'];
    final status = transaction['status'] ?? 'unknown';
    final description = transaction['description'] ?? 'Transaction';
    final reference = transaction['reference'];
    final balanceBefore = transaction['balance_before'];
    final balanceAfter = transaction['balance_after'];
    final createdAt = transaction['created_at'] ?? '';
    
    // Parse amount safely
    double amountValue = 0.0;
    if (grossAmount is num) {
      amountValue = grossAmount.toDouble();
    } else if (grossAmount is String) {
      amountValue = double.tryParse(grossAmount) ?? 0.0;
    }
    
    // Determine UI based on SOURCE field
    IconData icon;
    Color iconColor;
    Color amountColor;
    String displayAmount;
    
    if (source == 'payment') {
      icon = Icons.shopping_bag;
      iconColor = Colors.red;
      amountColor = Colors.red;
      displayAmount = '-\$${amountValue.toStringAsFixed(2)}';
    } else if (source == 'wallet') {
      if (transactionType == 'top_up' || transactionType == 'topup') {
        icon = Icons.add_circle;
        iconColor = Colors.green;
        amountColor = Colors.green;
        displayAmount = '+\$${amountValue.toStringAsFixed(2)}';
      } else if (transactionType == 'withdrawal' || transactionType == 'withdraw') {
        icon = Icons.remove_circle;
        iconColor = Colors.orange;
        amountColor = Colors.orange;
        displayAmount = '-\$${amountValue.toStringAsFixed(2)}';
      } else {
        icon = Icons.swap_horiz;
        iconColor = Colors.blue;
        amountColor = Colors.blue;
        displayAmount = '\$${amountValue.toStringAsFixed(2)}';
      }
    } else {
      icon = Icons.help_outline;
      iconColor = Colors.grey;
      amountColor = Colors.grey;
      displayAmount = '\$${amountValue.toStringAsFixed(2)}';
    }
    
    // Format date
    String formattedDate = '';
    try {
      final date = DateTime.parse(createdAt);
      formattedDate = '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      formattedDate = createdAt;
    }
    
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          description,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 4),
            Text(
              formattedDate,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (reference != null && reference.isNotEmpty) ...[
              SizedBox(height: 2),
              Text(
                'Order: $reference',
                style: TextStyle(
                  fontSize: 11, 
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (source == 'payment' && balanceBefore != null && balanceAfter != null) ...[
              SizedBox(height: 2),
              Text(
                'Balance: \$${balanceBefore} → \$${balanceAfter}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            if (status != 'completed') ...[
              SizedBox(height: 2),
              Text(
                'Status: $status',
                style: TextStyle(
                  fontSize: 11,
                  color: status == 'pending' ? Colors.orange : Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
        trailing: Text(
          displayAmount,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: amountColor,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// ✅ NEW: PAYNOW POLLING DIALOG WIDGET
// ============================================================================

class _PayNowPollingDialog extends StatefulWidget {
  final String instructions;
  final String reference;
  final double amount;
  final WalletService walletService;
  final VoidCallback onSuccess;

  const _PayNowPollingDialog({
    required this.instructions,
    required this.reference,
    required this.amount,
    required this.walletService,
    required this.onSuccess,
  });

  @override
  State<_PayNowPollingDialog> createState() => _PayNowPollingDialogState();
}

class _PayNowPollingDialogState extends State<_PayNowPollingDialog> {
  String _statusMessage = 'Waiting for payment confirmation...';
  bool _isPolling = true;
  int _pollCount = 0;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  Future<void> _startPolling() async {
    for (int i = 0; i < 24; i++) {
      if (!mounted || !_isPolling) break;
      
      setState(() {
        _pollCount = i + 1;
        _statusMessage = 'Checking payment status... (${_pollCount}/24)';
      });
      
      await Future.delayed(Duration(seconds: 5));
      
      print('🔍 Polling status (attempt ${_pollCount}/24)...');
      
      final status = await widget.walletService.checkPayNowStatus(widget.reference);
      
      if (status == null) {
        print('⚠️ Status check returned null');
        continue;
      }
      
      print('📥 Status: ${status['status']}, wallet_credited: ${status['wallet_credited']}');
      
      if (status['wallet_credited'] == true) {
        // Success!
        print('✅ Wallet credited!');
        if (mounted) {
          Navigator.pop(context);
          _showSuccessDialog();
          widget.onSuccess();
        }
        return;
      }
      
      if (status['status'] == 'failed' || status['status'] == 'cancelled') {
        // Failed
        print('❌ Payment failed or cancelled');
        if (mounted) {
          Navigator.pop(context);
          _showFailureDialog();
        }
        return;
      }
      
      // Update status message
      setState(() {
        _statusMessage = status['message'] ?? 'Waiting for confirmation...';
      });
    }
    
    // Timeout
    print('⏱️ Polling timeout');
    if (mounted) {
      Navigator.pop(context);
      _showTimeoutDialog();
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 40),
            SizedBox(width: 12),
            Expanded(child: Text('Payment Successful!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '\$${widget.amount.toStringAsFixed(2)} has been added to your wallet.',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: Text('Great!'),
          ),
        ],
      ),
    );
  }

  void _showFailureDialog() {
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
        content: Text('Payment was not completed. Please try again.'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showTimeoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.access_time, color: Colors.orange),
            SizedBox(width: 8),
            Text('Payment Timeout'),
          ],
        ),
        content: Text(
          'Payment confirmation timed out. If money was deducted, it will be credited automatically. Contact support if needed.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: AlertDialog(
        title: Text('Payment in Progress'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            
            // Instructions
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.instructions,
                style: TextStyle(fontSize: 13),
              ),
            ),
            
            SizedBox(height: 20),
            
            // Status message
            Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _isPolling = false);
              Navigator.pop(context);
            },
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
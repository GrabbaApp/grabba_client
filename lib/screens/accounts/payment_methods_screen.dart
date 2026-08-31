import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({Key? key}) : super(key: key);

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  String selectedPaymentMethod = 'cash'; // Default
  String? ecocashNumber;
  double grabbaWalletBalance = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPaymentInfo();
  }

  Future<void> _loadPaymentInfo() async {
    setState(() {
      _isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();
    setState(() {
      selectedPaymentMethod = prefs.getString('default_payment_method') ?? 'cash';
      ecocashNumber = prefs.getString('ecocash_number');
      grabbaWalletBalance = prefs.getDouble('grabba_wallet_balance') ?? 0.0;
      _isLoading = false;
    });
  }

  Future<void> _setDefaultPaymentMethod(String method) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_payment_method', method);
    
    setState(() {
      selectedPaymentMethod = method;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_getPaymentMethodName(method)} set as default'),
        backgroundColor: Colors.green,
      ),
    );
  }

  String _getPaymentMethodName(String method) {
    switch (method) {
      case 'ecocash':
        return 'Ecocash';
      case 'grabba_wallet':
        return 'Grabba Wallet';
      case 'cash':
        return 'Cash on Delivery';
      default:
        return method;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Payment Methods'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Colors.green),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Methods'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.green.shade400, Colors.green.shade600],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose Your Payment Method',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select how you\'d like to pay for your orders',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Mobile Money Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'MOBILE MONEY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Ecocash
            _buildPaymentCard(
              method: 'ecocash',
              icon: Icons.phone_android,
              title: 'Ecocash',
              subtitle: ecocashNumber != null 
                  ? 'Linked: $ecocashNumber'
                  : 'Tap to add your number',
              iconColor: Colors.orange,
              iconBackgroundColor: Colors.orange.shade50,
              onTap: () => _showEcocashDialog(),
            ),

            // Grabba Wallet
            _buildPaymentCard(
              method: 'grabba_wallet',
              icon: Icons.account_balance_wallet,
              title: 'Grabba Wallet',
              subtitle: 'Balance: \$${grabbaWalletBalance.toStringAsFixed(2)}',
              iconColor: Colors.green,
              iconBackgroundColor: Colors.green.shade50,
              trailing: TextButton(
                onPressed: () => _showTopUpDialog(),
                child: const Text('Top Up'),
              ),
            ),

            const SizedBox(height: 20),

            // Other Methods Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'OTHER METHODS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Cash on Delivery
            _buildPaymentCard(
              method: 'cash',
              icon: Icons.money,
              title: 'Cash on Delivery',
              subtitle: 'Pay with cash when your order arrives',
              iconColor: Colors.blue,
              iconBackgroundColor: Colors.blue.shade50,
            ),

            const SizedBox(height: 30),

            // Info Box
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your default payment method will be used automatically at checkout',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard({
    required String method,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required Color iconBackgroundColor,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    final isSelected = selectedPaymentMethod == method;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? Colors.green : Colors.grey.shade200,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ?? () => _setDefaultPaymentMethod(method),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: iconBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 16),

                // Title and subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),

                // Trailing (radio or custom widget)
                trailing ??
                    Radio<String>(
                      value: method,
                      groupValue: selectedPaymentMethod,
                      onChanged: (value) {
                        if (value != null) {
                          _setDefaultPaymentMethod(value);
                        }
                      },
                      activeColor: Colors.green,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEcocashDialog() {
    final controller = TextEditingController(text: ecocashNumber ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.phone_android, color: Colors.orange, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('Add Ecocash Number'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your Ecocash mobile number',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: '0771234567',
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('ecocash_number', controller.text);
                
                setState(() {
                  ecocashNumber = controller.text;
                  selectedPaymentMethod = 'ecocash';
                });

                await prefs.setString('default_payment_method', 'ecocash');

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ecocash number added successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showTopUpDialog() {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.account_balance_wallet, color: Colors.green, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('Top Up Wallet'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Balance: \$${grabbaWalletBalance.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                hintText: '10.00',
                prefixText: '\$ ',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Quick amounts
            Wrap(
              spacing: 8,
              children: [
                _buildQuickAmount('\$5', () => amountController.text = '5'),
                _buildQuickAmount('\$10', () => amountController.text = '10'),
                _buildQuickAmount('\$20', () => amountController.text = '20'),
                _buildQuickAmount('\$50', () => amountController.text = '50'),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text);
              if (amount != null && amount > 0) {
                // TODO: Integrate with payment gateway
                final newBalance = grabbaWalletBalance + amount;
                
                final prefs = await SharedPreferences.getInstance();
                await prefs.setDouble('grabba_wallet_balance', newBalance);
                
                setState(() {
                  grabbaWalletBalance = newBalance;
                });

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Successfully added \$${amount.toStringAsFixed(2)} to your wallet!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Top Up'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAmount(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.green.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}       
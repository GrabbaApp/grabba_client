import 'package:flutter/material.dart';
import 'package:grabba_app/providers/cart_provider.dart';
import 'package:grabba_app/providers/order_monitor_provider.dart';
import 'package:grabba_app/providers/theme_provider.dart'; // ✅ Add this
import 'package:grabba_app/config/app_theme.dart'; // ✅ Add this
import 'package:grabba_app/screens/Wallet/wallet_screen.dart';
import 'package:grabba_app/screens/checkout_screen.dart';
import 'package:grabba_app/screens/splashscreen.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/login.dart';
import 'screens/home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authProvider = AuthProvider();
  await authProvider.checkAuthStatus();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => OrderMonitorProvider()),
      ],
      child: Grabba(),
    ),
  );
}

class Grabba extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
     WidgetsBinding.instance.addPostFrameCallback((_) {
      final orderMonitor = Provider.of<OrderMonitorProvider>(context, listen: false);
      orderMonitor.startMonitoring();
    });
    return Consumer<ThemeProvider>( // ✅ Add Consumer for theme
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: "Grabba",
          debugShowCheckedModeBanner: false,
          
          // ✅ Add theme configuration
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          
          home: Consumer<AuthProvider>(
            builder: (_, auth, __) =>
                auth.isLoggedIn ? HomeScreen() : SplashScreen(),
          ),
          routes: {
            '/login': (context) => const LoginScreen(),
            '/home': (context) => const HomeScreen(),
            '/checkout': (context) => const CheckoutScreen(),
            '/wallet': (context) => WalletScreen(),
          },
        );
      },
    );
  }
}
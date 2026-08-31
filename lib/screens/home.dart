import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:grabba_app/config/app_theme.dart';
import 'package:grabba_app/api/api_service.dart';
import 'package:grabba_app/providers/cart_provider.dart';
import 'package:grabba_app/screens/Wallet/wallet_screen.dart';
import 'package:grabba_app/screens/accounts/account_screen.dart';
import 'package:grabba_app/screens/pharmacy/pharmacy_detail_screen.dart';
import 'package:grabba_app/screens/restaurants/restaurant_detail_page.dart';
import 'package:grabba_app/screens/search_screen.dart';
import 'package:grabba_app/widgets/banner_slider.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';
import 'odering/orders.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _api = ApiService();
  List<dynamic> _restaurants = [];
  List<dynamic> _pharmacies = [];
  List<Map<String, String>> _foodCategories = [];
  List<Map<String, String>> _pharmacyCategories = [];
  bool _isLoading = true;

  String _currentAddress = 'Getting location...';
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      final permission = await Permission.location.request();
      if (permission.isGranted) {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          String address = place.subLocality?.isNotEmpty == true
              ? place.subLocality!
              : place.locality?.isNotEmpty == true
                  ? place.locality!
                  : place.administrativeArea ?? 'Current Location';
          setState(() {
            _currentAddress = address;
            _isLoadingLocation = false;
          });
        }
      } else {
        setState(() {
          _currentAddress = 'Harare, Zimbabwe';
          _isLoadingLocation = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('Location permission denied. Using default location.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _currentAddress = 'Harare, Zimbabwe';
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final venues = await Future.wait([
        _api.getRestaurants(),
        _api.getPharmacies(),
      ]);
      final restaurants = venues[0]
          .where((restaurant) => restaurant['is_approved'] == true)
          .toList();
      final pharmacies = venues[1]
          .where((pharmacy) => pharmacy['is_approved'] == true)
          .toList();

      final productGroups = await Future.wait([
        Future.wait(restaurants.map((restaurant) =>
            _api.getRestaurantProducts(restaurant['id'].toString()))),
        Future.wait(pharmacies.map(
            (pharmacy) => _api.getPharmacyProducts(pharmacy['id'].toString()))),
      ]);

      if (!mounted) return;
      setState(() {
        _restaurants = restaurants;
        _pharmacies = pharmacies;
        _foodCategories = _categoriesFromProducts(productGroups[0]);
        _pharmacyCategories = _categoriesFromProducts(productGroups[1]);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, String>> _categoriesFromProducts(
      List<List<dynamic>> productGroups) {
    final categories = <String, Map<String, String>>{};

    for (final products in productGroups) {
      for (final product in products) {
        final label = product['category']?.toString().trim() ?? '';
        if (label.isEmpty) continue;

        final imageUrl = product['image_url']?.toString().trim() ?? '';
        final key = label.toLowerCase();
        final existing = categories[key];
        if (existing == null ||
            (existing['imageUrl']!.isEmpty && imageUrl.isNotEmpty)) {
          categories[key] = {'label': label, 'imageUrl': imageUrl};
        }
      }
    }

    return categories.values.toList()
      ..sort((a, b) => a['label']!.compareTo(b['label']!));
  }

  void _showLocationOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Select Location',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    const Icon(Icons.my_location, color: AppTheme.primaryGreen),
              ),
              title: const Text('Use current location'),
              subtitle: Text(_currentAddress),
              trailing: _isLoadingLocation
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.primaryGreen),
                    )
                  : const Icon(Icons.check_circle,
                      color: AppTheme.primaryGreen),
              onTap: () {
                Navigator.pop(context);
                _getCurrentLocation();
              },
            ),
            const Divider(),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.home, color: Colors.blue.shade400),
              ),
              title: const Text('Saved Addresses'),
              subtitle: const Text('Coming soon'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Saved addresses coming soon!'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning 👋'
        : hour < 17
            ? 'Good afternoon 👋'
            : 'Good evening 👋';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        body: Column(
          children: [
            _buildHeader(greeting),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildFoodTab(),
                  _buildPharmacyTab(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────

  Widget _buildHeader(String greeting) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryGreenDark, AppTheme.primaryGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Location row + cart
              Row(
                children: [
                  GestureDetector(
                    onTap: _showLocationOptions,
                    child: Row(
                      children: [
                        const Icon(Icons.location_on,
                            color: Colors.white70, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          _isLoadingLocation
                              ? 'Getting location...'
                              : _currentAddress,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500),
                        ),
                        const Icon(Icons.keyboard_arrow_down,
                            color: Colors.white70, size: 18),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Consumer<CartProvider>(
                    builder: (context, cart, _) => GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/checkout'),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.shopping_bag_outlined,
                                color: Colors.white, size: 22),
                          ),
                          if (cart.totalQuantity > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                    color: Colors.red, shape: BoxShape.circle),
                                child: Center(
                                  child: Text(
                                    '${cart.totalQuantity}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Greeting + headline
              Text(greeting,
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 4),
              const Text(
                'What would you like\ntoday?',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    height: 1.2),
              ),

              const SizedBox(height: 18),

              // Search bar
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, color: Colors.grey[400], size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'Restaurants, food, medicine...',
                        style: TextStyle(color: Colors.grey[400], fontSize: 15),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.mic,
                            color: AppTheme.primaryGreen, size: 18),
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

  // ─── Tab bar ──────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey[600],
          indicator: BoxDecoration(
            color: AppTheme.primaryGreen,
            borderRadius: BorderRadius.circular(10),
          ),
          indicatorPadding: const EdgeInsets.all(4),
          tabs: const [
            Tab(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.restaurant, size: 17),
                  SizedBox(width: 6),
                  Text('Food',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                ],
              ),
            ),
            Tab(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_pharmacy, size: 17),
                  SizedBox(width: 6),
                  Text('Pharmacy',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Food tab ─────────────────────────────────────────────────────────────

  Widget _buildFoodTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BannerSlider(
            vendorType: 'restaurant',
            fallback: _buildFoodBanner(),
          ),
          _buildCategories(
            items: _foodCategories,
            activeColor: AppTheme.primaryGreen,
            searchType: 'Restaurants',
          ),
          _buildSectionHeader('Top picks on Grabba™'),
          _isLoading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primaryGreen)),
                )
              : _restaurants.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: Text('No restaurants available')),
                    )
                  : SizedBox(
                      height: 310,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _restaurants.length,
                        itemBuilder: (_, i) =>
                            _buildRestaurantCard(_restaurants[i]),
                      ),
                    ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ─── Pharmacy tab ─────────────────────────────────────────────────────────

  Widget _buildPharmacyTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BannerSlider(
            vendorType: 'pharmacy',
            fallback: _buildPharmacyBanner(),
          ),
          _buildCategories(
            items: _pharmacyCategories,
            activeColor: const Color(0xFF4A90E2),
            searchType: 'Pharmacies',
          ),
          _buildSectionHeader('Popular pharmacies'),
          _isLoading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primaryGreen)),
                )
              : _pharmacies.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: Text('No pharmacies available')),
                    )
                  : SizedBox(
                      height: 310,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _pharmacies.length,
                        itemBuilder: (_, i) =>
                            _buildPharmacyCard(_pharmacies[i]),
                      ),
                    ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ─── Banners ──────────────────────────────────────────────────────────────

  Widget _buildFoodBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.creditedGreen, AppTheme.primaryGreen],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 50,
              bottom: -32,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '🔥  LIMITED OFFER',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Get 50% Off\nYour First Order!',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                height: 1.25),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SearchScreen()),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Order Now →',
                                style: TextStyle(
                                    color: AppTheme.primaryGreen,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text('🍟', style: TextStyle(fontSize: 68)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPharmacyBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4A90E2), Color(0xFF2C5FB5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '💊  HEALTH20',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Get 20% Off\nHealth Essentials!',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                height: 1.25),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Shop Now →',
                              style: TextStyle(
                                  color: Color(0xFF4A90E2),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text('💊', style: TextStyle(fontSize: 68)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Categories ───────────────────────────────────────────────────────────

  Widget _buildCategories({
    required List<Map<String, String>> items,
    required Color activeColor,
    required String searchType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Text('Categories',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        if (_isLoading && items.isEmpty)
          const SizedBox(
            height: 88,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (items.isEmpty)
          const SizedBox(
            height: 88,
            child: Center(child: Text('No categories available')),
          )
        else
          SizedBox(
            height: 88,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final isActive = i == 0;
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SearchScreen(
                        initialQuery: items[i]['label']!,
                        initialCategory: searchType,
                      ),
                    ),
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: isActive ? activeColor : Colors.grey[100],
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: isActive
                                ? [
                                    BoxShadow(
                                      color:
                                          activeColor.withValues(alpha: 0.35),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    )
                                  ]
                                : null,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _categoryImage(items[i]['imageUrl'] ?? ''),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(items[i]['label']!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isActive ? FontWeight.w600 : FontWeight.w500,
                              color: isActive ? activeColor : Colors.grey[700],
                            )),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _categoryImage(String imageUrl) {
    const fallback = AssetImage('assets/images/category_fallback.png');

    if (imageUrl.isEmpty) {
      return const Image(image: fallback, fit: BoxFit.cover);
    }

    return Image.network(
      imageUrl,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Image(image: fallback, fit: BoxFit.cover),
    );
  }

  // ─── Section header ───────────────────────────────────────────────────────

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen())),
            child: const Text('See all',
                style: TextStyle(
                    color: AppTheme.primaryGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ─── Restaurant card ──────────────────────────────────────────────────────

  Widget _buildRestaurantCard(dynamic r) {
    final name = r['name'] ?? '';
    final cuisine = r['cuisine_type'] ?? '';
    final time = r['delivery_time'] ?? '25-35 min';
    final rating = r['rating']?.toString() ?? '4.5';
    final reviews = '(${r['reviews_count'] ?? 0}+)';
    final isFree = r['delivery_fee'] == 0;
    final deliveryFee =
        isFree ? 'Free Delivery' : '\$${r['delivery_fee']} Delivery';
    final imageUrl = r['image_url'] ??
        'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400';
    final id = r['id'];
    final distanceKm = r['distance_km']?.toDouble();

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RestaurantDetailScreen(
            restaurantId: id,
            restaurantName: name,
            rating: rating,
            deliveryTime: time,
            imageUrl: imageUrl,
            restaurantType: 'restaurant',
          ),
        ),
      ),
      child: Container(
        width: 260,
        margin: const EdgeInsets.only(right: 16, bottom: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                  child: Image.network(
                    imageUrl,
                    height: 175,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 175,
                      color: Colors.grey[200],
                      child: const Icon(Icons.restaurant,
                          size: 48, color: Colors.grey),
                    ),
                  ),
                ),
                // Distance chip
                if (distanceKm != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _chip(
                      color: AppTheme.primaryGreen,
                      child: Row(children: [
                        const Icon(Icons.location_on,
                            size: 11, color: Colors.white),
                        const SizedBox(width: 3),
                        Text('${distanceKm.toStringAsFixed(1)} km',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ]),
                    ),
                  ),
                // Favourite button
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 6)
                      ],
                    ),
                    child: const Icon(Icons.favorite_border,
                        size: 17, color: Colors.grey),
                  ),
                ),
                // Delivery time chip
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: _chip(
                    color: Colors.white,
                    child: Row(children: [
                      Icon(Icons.access_time,
                          size: 11, color: Colors.grey[600]),
                      const SizedBox(width: 3),
                      Text(time,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600)),
                    ]),
                    shadow: true,
                  ),
                ),
              ],
            ),

            // Info area
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      _ratingBadge(rating, reviews,
                          bgColor: const Color(0xFFFFF8E1),
                          starColor: const Color(0xFFFFC107),
                          textColor: const Color(0xFF795548)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.restaurant, size: 13, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(cuisine,
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey[600]),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.delivery_dining,
                          size: 14,
                          color: isFree
                              ? AppTheme.primaryGreen
                              : Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(deliveryFee,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isFree
                                  ? AppTheme.primaryGreen
                                  : Colors.grey[500])),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Pharmacy card ────────────────────────────────────────────────────────

  Widget _buildPharmacyCard(dynamic p) {
    final name = p['name'] ?? '';
    final time = p['delivery_time'] ?? '30-40 min';
    final rating = p['rating']?.toString() ?? '4.5';
    final reviews = '(${p['reviews_count'] ?? 0}+)';
    final isFree = p['delivery_fee'] == 0;
    final deliveryFee =
        isFree ? 'Free Delivery' : '\$${p['delivery_fee']} Delivery';
    final imageUrl = p['image_url'] ??
        'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?w=400';
    final id = p['id'];
    final distanceKm = p['distance_km']?.toDouble();

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PharmacyDetailScreen(
            pharmacyId: id,
            pharmacyName: name,
            rating: rating,
            deliveryTime: time,
            imageUrl: imageUrl,
            pharmacyType: 'pharmacy',
          ),
        ),
      ),
      child: Container(
        width: 260,
        margin: const EdgeInsets.only(right: 16, bottom: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                  child: Image.network(
                    imageUrl,
                    height: 175,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 175,
                      color: Colors.blue[50],
                      child: const Icon(Icons.local_pharmacy,
                          size: 48, color: Color(0xFF4A90E2)),
                    ),
                  ),
                ),
                if (distanceKm != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _chip(
                      color: const Color(0xFF4A90E2),
                      child: Row(children: [
                        const Icon(Icons.location_on,
                            size: 11, color: Colors.white),
                        const SizedBox(width: 3),
                        Text('${distanceKm.toStringAsFixed(1)} km',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ]),
                    ),
                  ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 6)
                      ],
                    ),
                    child: const Icon(Icons.favorite_border,
                        size: 17, color: Colors.grey),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: _chip(
                    color: Colors.white,
                    child: Row(children: [
                      Icon(Icons.access_time,
                          size: 11, color: Colors.grey[600]),
                      const SizedBox(width: 3),
                      Text(time,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600)),
                    ]),
                    shadow: true,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      _ratingBadge(rating, reviews,
                          bgColor: const Color(0xFFE3F2FD),
                          starColor: const Color(0xFFFFC107),
                          textColor: const Color(0xFF37474F)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.local_pharmacy,
                          size: 13, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Text('Health & Wellness',
                          style:
                              TextStyle(fontSize: 13, color: Colors.grey[600])),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.delivery_dining,
                          size: 14,
                          color: isFree
                              ? const Color(0xFF4A90E2)
                              : Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(deliveryFee,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isFree
                                  ? const Color(0xFF4A90E2)
                                  : Colors.grey[500])),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Bottom nav ───────────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primaryGreen,
        unselectedItemColor: Colors.grey[400],
        backgroundColor: Colors.transparent,
        elevation: 0,
        currentIndex: 0,
        selectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
        onTap: (i) {
          if (i == 1) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen()));
          } else if (i == 2) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const OrdersScreen()));
          } else if (i == 3) {
            Navigator.push(
                context, MaterialPageRoute(builder: (_) => WalletScreen()));
          } else if (i == 4) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AccountScreen()));
          }
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: 'Explore'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(
              icon: Icon(Icons.shopping_bag_outlined),
              activeIcon: Icon(Icons.shopping_bag),
              label: 'Orders'),
          BottomNavigationBarItem(
              icon: Icon(Icons.wallet),
              activeIcon: Icon(Icons.wallet_outlined),
              label: 'Wallet'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Account'),
        ],
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Widget _chip({
    required Color color,
    required Widget child,
    bool shadow = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: shadow
            ? [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1), blurRadius: 6)
              ]
            : null,
      ),
      child: child,
    );
  }

  Widget _ratingBadge(
    String rating,
    String reviews, {
    required Color bgColor,
    required Color starColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, size: 13, color: starColor),
          const SizedBox(width: 3),
          Text(rating,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: textColor)),
          Text(' $reviews',
              style: TextStyle(fontSize: 11, color: Colors.grey[500])),
        ],
      ),
    );
  }
}

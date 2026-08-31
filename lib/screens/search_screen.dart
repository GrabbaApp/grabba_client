import 'package:flutter/material.dart';
import 'package:grabba_app/api/api_service.dart';
import 'package:grabba_app/screens/pharmacy/pharmacy_detail_screen.dart';
import 'package:grabba_app/screens/restaurants/restaurant_detail_page.dart';

class SearchScreen extends StatefulWidget {
  final String initialQuery;
  final String initialCategory;

  const SearchScreen({
    Key? key,
    this.initialQuery = '',
    this.initialCategory = 'All',
  }) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ApiService _api = ApiService();

  List<dynamic> _allRestaurants = [];
  List<dynamic> _allPharmacies = [];
  List<dynamic> _searchResults = [];
  final Map<String, List<dynamic>> _restaurantProducts = {};
  final Map<String, List<dynamic>> _pharmacyProducts = {};

  bool _isLoading = false;
  bool _isLoadingData = true;
  String _searchQuery = '';

  // Filter options
  String _selectedCategory = 'All'; // All, Restaurants, Pharmacies
  double _maxDistance = 100.0; // km
  bool _freeDeliveryOnly = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _searchController.text = widget.initialQuery;
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;
    setState(() => _isLoadingData = true);

    try {
      final venues = await Future.wait([
        _api.getRestaurants(),
        _api.getPharmacies(),
      ]);
      final restaurants =
          venues[0].where((r) => r['is_approved'] == true).toList();
      final pharmacies =
          venues[1].where((p) => p['is_approved'] == true).toList();

      final productGroups = await Future.wait([
        Future.wait(restaurants
            .map((r) => _api.getRestaurantProducts(r['id'].toString()))),
        Future.wait(pharmacies
            .map((p) => _api.getPharmacyProducts(p['id'].toString()))),
      ]);

      if (!mounted) return;
      setState(() {
        _allRestaurants = restaurants;
        _allPharmacies = pharmacies;
        for (var i = 0; i < restaurants.length; i++) {
          _restaurantProducts[restaurants[i]['id'].toString()] =
              productGroups[0][i];
        }
        for (var i = 0; i < pharmacies.length; i++) {
          _pharmacyProducts[pharmacies[i]['id'].toString()] =
              productGroups[1][i];
        }
        _isLoadingData = false;
      });
      if (widget.initialQuery.isNotEmpty) {
        _performSearch(widget.initialQuery);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingData = false);
    }
  }

  void _performSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _searchQuery = '';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _searchQuery = query.toLowerCase();
    });

    List<dynamic> results = [];

    // Search restaurants
    if (_selectedCategory == 'All' || _selectedCategory == 'Restaurants') {
      final restaurantMatches = _allRestaurants.where((r) {
        final name = r['name'].toString().toLowerCase();
        final cuisine = (r['cuisine_type'] ?? '').toString().toLowerCase();
        final products = _restaurantProducts[r['id'].toString()] ?? const [];
        final matchesProduct = products.any((product) {
          final productName = (product['name'] ?? '').toString().toLowerCase();
          final category = (product['category'] ?? '').toString().toLowerCase();
          return productName.contains(_searchQuery) ||
              category.contains(_searchQuery);
        });
        final matchesQuery = name.contains(_searchQuery) ||
            cuisine.contains(_searchQuery) ||
            matchesProduct;

        // Apply filters
        if (_freeDeliveryOnly && r['delivery_fee'] != 0) return false;
        if (r['distance_km'] != null && r['distance_km'] > _maxDistance)
          return false;

        return matchesQuery;
      }).toList();

      // Add type identifier
      for (var r in restaurantMatches) {
        r['search_type'] = 'restaurant';
      }
      results.addAll(restaurantMatches);
    }

    // Search pharmacies
    if (_selectedCategory == 'All' || _selectedCategory == 'Pharmacies') {
      final pharmacyMatches = _allPharmacies.where((p) {
        final name = p['name'].toString().toLowerCase();
        final products = _pharmacyProducts[p['id'].toString()] ?? const [];
        final matchesProduct = products.any((product) {
          final productName = (product['name'] ?? '').toString().toLowerCase();
          final category = (product['category'] ?? '').toString().toLowerCase();
          return productName.contains(_searchQuery) ||
              category.contains(_searchQuery);
        });
        final matchesQuery = name.contains(_searchQuery) || matchesProduct;

        // Apply filters
        if (_freeDeliveryOnly && p['delivery_fee'] != 0) return false;
        if (p['distance_km'] != null && p['distance_km'] > _maxDistance)
          return false;

        return matchesQuery;
      }).toList();

      // Add type identifier
      for (var p in pharmacyMatches) {
        p['search_type'] = 'pharmacy';
      }
      results.addAll(pharmacyMatches);
    }

    // Sort by distance (closest first)
    results.sort((a, b) {
      final distA = a['distance_km'] ?? double.infinity;
      final distB = b['distance_km'] ?? double.infinity;
      return distA.compareTo(distB);
    });

    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Filter & Sort',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Category filter
              const Text('Category',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: ['All', 'Restaurants', 'Pharmacies'].map((category) {
                  final isSelected = _selectedCategory == category;
                  return ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setModalState(() => _selectedCategory = category);
                      setState(() => _selectedCategory = category);
                    },
                    selectedColor: Colors.green,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              // Distance filter
              const Text('Maximum Distance',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _maxDistance,
                      min: 1,
                      max: 100,
                      divisions: 99,
                      label: '${_maxDistance.toInt()} km',
                      activeColor: Colors.green,
                      onChanged: (value) {
                        setModalState(() => _maxDistance = value);
                        setState(() => _maxDistance = value);
                      },
                    ),
                  ),
                  Text(
                    '${_maxDistance.toInt()} km',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Free delivery filter
              CheckboxListTile(
                title: const Text('Free Delivery Only'),
                value: _freeDeliveryOnly,
                onChanged: (value) {
                  setModalState(() => _freeDeliveryOnly = value!);
                  setState(() => _freeDeliveryOnly = value!);
                },
                activeColor: Colors.green,
                contentPadding: EdgeInsets.zero,
              ),

              const SizedBox(height: 20),

              // Apply button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    if (_searchQuery.isNotEmpty) {
                      _performSearch(_searchController.text);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Apply Filters',
                      style: TextStyle(fontSize: 16)),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Container(
          height: 45,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search restaurants, pharmacies...',
              border: InputBorder.none,
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: () {
                        _searchController.clear();
                        _performSearch('');
                      },
                    )
                  : null,
            ),
            onChanged: _performSearch,
          ),
        ),
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.filter_list, color: Colors.white),
                if (_selectedCategory != 'All' ||
                    _freeDeliveryOnly ||
                    _maxDistance < 100)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : _searchQuery.isEmpty
              ? _buildSearchSuggestions()
              : _buildSearchResults(),
    );
  }

  Widget _buildSearchSuggestions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Popular Searches',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              'Pizza',
              'Burgers',
              'Chinese',
              'Italian',
              'Medicine',
              'Health Products',
            ].map((term) => _buildSuggestionChip(term)).toList(),
          ),
          const SizedBox(height: 30),
          const Text(
            'Categories',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildCategoryTile(
            icon: Icons.restaurant,
            title: 'Restaurants',
            subtitle: '${_allRestaurants.length} available',
            color: Colors.green,
            onTap: () {
              setState(() {
                _selectedCategory = 'Restaurants';
                _searchController.text = '';
              });
              _performSearch('');
            },
          ),
          const SizedBox(height: 12),
          _buildCategoryTile(
            icon: Icons.local_pharmacy,
            title: 'Pharmacies',
            subtitle: '${_allPharmacies.length} available',
            color: Colors.blue,
            onTap: () {
              setState(() {
                _selectedCategory = 'Pharmacies';
                _searchController.text = '';
              });
              _performSearch('');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(String term) {
    return GestureDetector(
      onTap: () {
        _searchController.text = term;
        _performSearch(term);
      },
      child: Chip(
        label: Text(term),
        avatar: const Icon(Icons.search, size: 16),
        backgroundColor: Colors.grey[100],
      ),
    );
  }

  Widget _buildCategoryTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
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
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Text(
              'No results found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Try searching with different keywords',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_searchResults.length} results found',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_selectedCategory != 'All' ||
                  _freeDeliveryOnly ||
                  _maxDistance < 100)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedCategory = 'All';
                      _freeDeliveryOnly = false;
                      _maxDistance = 100.0;
                    });
                    _performSearch(_searchController.text);
                  },
                  icon: const Icon(Icons.clear, size: 16),
                  label: const Text('Clear filters'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _searchResults.length,
            itemBuilder: (context, index) {
              final item = _searchResults[index];
              final isRestaurant = item['search_type'] == 'restaurant';

              return _buildSearchResultCard(
                item: item,
                isRestaurant: isRestaurant,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultCard({
    required Map<String, dynamic> item,
    required bool isRestaurant,
  }) {
    final distance = item['distance_km'];
    final hasDistance = distance != null;
    final matchingCategory = _matchingProductCategory(item, isRestaurant);

    return GestureDetector(
      onTap: () {
        if (isRestaurant) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RestaurantDetailScreen(
                restaurantId: item['id'],
                restaurantName: item['name'],
                rating: item['rating']?.toString() ?? '4.5',
                deliveryTime: item['delivery_time'] ?? '30-40 min',
                imageUrl: item['image_url'] ?? '',
                restaurantType: 'restaurant',
                initialCategory: matchingCategory,
              ),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PharmacyDetailScreen(
                pharmacyId: item['id'],
                pharmacyName: item['name'],
                rating: item['rating']?.toString() ?? '4.5',
                deliveryTime: item['delivery_time'] ?? '30-40 min',
                imageUrl: item['image_url'] ?? '',
                pharmacyType: 'pharmacy',
                initialCategory: matchingCategory,
              ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: Image.network(
                item['image_url'] ?? '',
                width: 120,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 120,
                  height: 120,
                  color: Colors.grey[300],
                  child: Icon(
                    isRestaurant ? Icons.restaurant : Icons.local_pharmacy,
                    size: 40,
                    color: Colors.grey[500],
                  ),
                ),
              ),
            ),

            // Details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isRestaurant
                            ? Colors.green.shade50
                            : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isRestaurant
                                ? Icons.restaurant
                                : Icons.local_pharmacy,
                            size: 12,
                            color: isRestaurant ? Colors.green : Colors.blue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isRestaurant ? 'Restaurant' : 'Pharmacy',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isRestaurant ? Colors.green : Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Name
                    Text(
                      item['name'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 4),

                    // Cuisine/Category
                    if (isRestaurant && item['cuisine_type'] != null)
                      Text(
                        item['cuisine_type'],
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),

                    const SizedBox(height: 8),

                    // Distance and delivery time
                    Row(
                      children: [
                        if (hasDistance) ...[
                          Icon(Icons.location_on,
                              size: 14, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            '${distance.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Icon(Icons.access_time,
                            size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          item['delivery_time'] ?? '30-40 min',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    // Rating and delivery fee
                    Row(
                      children: [
                        Icon(Icons.star, size: 14, color: Colors.amber),
                        const SizedBox(width: 4),
                        Text(
                          item['rating']?.toString() ?? '4.5',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          item['delivery_fee'] == 0
                              ? 'Free Delivery'
                              : '\$${item['delivery_fee']} Delivery',
                          style: TextStyle(
                            fontSize: 11,
                            color: item['delivery_fee'] == 0
                                ? Colors.green
                                : Colors.grey[600],
                            fontWeight: item['delivery_fee'] == 0
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _matchingProductCategory(
      Map<String, dynamic> venue, bool isRestaurant) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return null;

    final products = isRestaurant
        ? _restaurantProducts[venue['id'].toString()] ?? const []
        : _pharmacyProducts[venue['id'].toString()] ?? const [];

    for (final product in products) {
      final category = product['category']?.toString().trim() ?? '';
      if (category.toLowerCase() == query) return category;
    }

    for (final product in products) {
      final category = product['category']?.toString().trim() ?? '';
      if (category.isNotEmpty && category.toLowerCase().contains(query)) {
        return category;
      }
    }

    return null;
  }
}

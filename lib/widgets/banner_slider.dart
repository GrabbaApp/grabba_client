import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:grabba_app/api/api_service.dart';
import 'package:grabba_app/screens/pharmacy/pharmacy_detail_screen.dart';
import 'package:grabba_app/screens/restaurants/restaurant_detail_page.dart';

/// Fetches and displays the active promo banners for a vendor type
/// (`restaurant` or `pharmacy`) as an auto-scrolling slider.
///
/// Falls back to [fallback] while loading and whenever there are no
/// active banners, so the home screen never shows an empty gap.
class BannerSlider extends StatefulWidget {
  final String vendorType;
  final Widget fallback;

  const BannerSlider({
    Key? key,
    required this.vendorType,
    required this.fallback,
  }) : super(key: key);

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  final ApiService _api = ApiService();
  final PageController _pageController = PageController();
  Timer? _autoScrollTimer;

  List<dynamic> _banners = [];
  bool _isLoading = true;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _loadBanners();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadBanners() async {
    final banners = await _api.getActiveBanners(widget.vendorType);
    if (!mounted) return;
    setState(() {
      _banners = banners;
      _isLoading = false;
    });
    if (_banners.length > 1) _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pageController.hasClients || _banners.isEmpty) return;
      final next = (_currentPage + 1) % _banners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  String _resolveImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiService.baseUrl}$path';
  }

  void _onBannerTap(dynamic banner) {
    final linkType = banner['link_type'];
    if (linkType == 'vendor') {
      final vendorId = banner['vendor_id']?.toString();
      if (vendorId == null) return;
      final vendorName = banner['vendor_name']?.toString() ?? '';
      if (widget.vendorType == 'restaurant') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RestaurantDetailScreen(
              restaurantId: vendorId,
              restaurantName: vendorName,
              rating: '',
              deliveryTime: '',
              imageUrl: '',
              restaurantType: 'restaurant',
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PharmacyDetailScreen(
              pharmacyId: vendorId,
              pharmacyName: vendorName,
              rating: '',
              deliveryTime: '',
              imageUrl: '',
              pharmacyType: 'pharmacy',
            ),
          ),
        );
      }
    } else if (linkType == 'external') {
      final target = banner['link_target']?.toString();
      if (target == null || target.isEmpty) return;
      launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _banners.isEmpty) {
      return widget.fallback;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          SizedBox(
            height: 160,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _banners.length,
              onPageChanged: (i) => setState(() => _currentPage = i),
              itemBuilder: (_, i) {
                final banner = _banners[i];
                final imageUrl = _resolveImageUrl(
                    banner['image_url']?.toString() ?? '');
                return GestureDetector(
                  onTap: () => _onBannerTap(banner),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.network(
                      imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image_not_supported,
                            size: 40, color: Colors.grey),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_banners.length > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_banners.length, (i) {
                final isActive = i == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: isActive ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive
                        ? Theme.of(context).primaryColor
                        : Colors.grey[300],
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:google_maps_flutter/google_maps_flutter.dart';

class DeliveryLocation {
  final LatLng coordinates;
  final String address;
  final double? latitude;
  final double? longitude;

  DeliveryLocation({
    required this.coordinates,
    required this.address,
  })  : latitude = coordinates.latitude,
        longitude = coordinates.longitude;

  Map<String, dynamic> toJson() => {
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory DeliveryLocation.fromJson(Map<String, dynamic> json) {
    return DeliveryLocation(
      coordinates: LatLng(
        json['latitude'] ?? 0.0,
        json['longitude'] ?? 0.0,
      ),
      address: json['address'] ?? '',
    );
  }

  @override
  String toString() {
    return 'DeliveryLocation(address: $address, lat: $latitude, lng: $longitude)';
  }
}
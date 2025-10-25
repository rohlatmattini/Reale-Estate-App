class AdvertisementProperty {
  final int id;
  final int ownerId;
  final String title;
  final String description;
  final String city;
  final String address;
  final String price;
  final String type;
  final List<String> images;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double lat;
  final double lng;

  AdvertisementProperty({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.city,
    required this.address,
    required this.price,
    required this.type,
    required this.images,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.lat,
    required this.lng,
  });

  factory AdvertisementProperty.fromJson(Map<String, dynamic> json) {
    return AdvertisementProperty(
      id: json['id'],
      ownerId: json['owner_id'],
      title: json['title'],
      description: json['description'],
      city: json['city'],
      address: json['address'],
      price: json['price'],
      type: json['type'],
      images: List<String>.from(json['images']),
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      lat: double.tryParse(json['lat']?.toString() ?? '0') ?? 33.5138, // إضافة
      lng: double.tryParse(json['lng']?.toString() ?? '0') ?? 36.2765, // إضافة
    );
  }
}

class AdvertisementVehicle {
  final int id;
  final int ownerId;
  final String brand;
  final String model;
  final String year;
  final String price;
  final String city;
  final List<String> images;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double lat;
  final double lng;

  AdvertisementVehicle({
    required this.id,
    required this.ownerId,
    required this.brand,
    required this.model,
    required this.year,
    required this.price,
    required this.city,
    required this.images,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.lat,
    required this.lng,
  });

  factory AdvertisementVehicle.fromJson(Map<String, dynamic> json) {
    return AdvertisementVehicle(
      id: json['id'],
      ownerId: json['owner_id'],
      brand: json['brand'],
      model: json['model'],
      year: json['year'],
      price: json['price'],
      city: json['city'],
      images: List<String>.from(json['images']),
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      lat: double.tryParse(json['lat']?.toString() ?? '0') ?? 33.5138, // إضافة
      lng: double.tryParse(json['lng']?.toString() ?? '0') ?? 36.2765, // إضافة
    );
  }
}
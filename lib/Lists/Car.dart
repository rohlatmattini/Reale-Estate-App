class Car {

  Car({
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

  final int? id;
  final int? ownerId;
  final String? brand;
  final String? model;
  final String? year;
  final String? price;
  final String? city;
  final List<String> images;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final double lat;
  final double lng;

  factory Car.fromJson(Map<String, dynamic> json){
    return Car(
      id: json["id"],
      ownerId: json["owner_id"],
      brand: json["brand"],
      model: json["model"],
      year: json["year"],
      price: json["price"],
      city: json["city"],
      images: json["images"] == null ? [] : List<String>.from(json["images"]!.map((x) => x)),
      status: json["status"],
      createdAt: DateTime.tryParse(json["created_at"] ?? ""),
      updatedAt: DateTime.tryParse(json["updated_at"] ?? ""),
      lat: double.tryParse(json['lat']?.toString() ?? '0') ?? 33.5138, // دمشق كافتراضي
      lng: double.tryParse(json['lng']?.toString() ?? '0') ?? 36.2765, // دمشق كافتراضي
    );


  }



}

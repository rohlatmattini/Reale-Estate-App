import 'dart:convert';

List<PropertyOwner> propertyOwnerFromJson(String str) => List<PropertyOwner>.from(json.decode(str).map((x) => PropertyOwner.fromJson(x)));

String propertyOwnerToJson(List<PropertyOwner> data) => json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class PropertyOwner {
  int id;
  int ownerId;
  String title;
  String description;
  String city;
  String? address;
  String price;
  Type type;
  List<String> images;
  Status status;
  DateTime createdAt;
  DateTime updatedAt;

  PropertyOwner({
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
  });

  factory PropertyOwner.fromJson(Map<String, dynamic> json) => PropertyOwner(
    id: json["id"] ?? 0,
    ownerId: json["owner_id"] ?? 0,
    title: json["title"] ?? '',
    description: json["description"] ?? '',
    city: json["city"] ?? '',
    address: json["address"],
    price: json["price"]?.toString() ?? '0',
    type: typeValues.map[json["type"]] ?? Type.APARTMENT,   // ← آمن
    images: json["images"] != null
        ? List<String>.from((json["images"] as List).map((x) => x.toString()))
        : [],  // ← لو ما في صور نخليها فاضية
    status: statusValues.map[json["status"]] ?? Status.PENDING, // ← آمن
    createdAt: DateTime.tryParse(json["created_at"] ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json["updated_at"] ?? '') ?? DateTime.now(),
  );

  // factory PropertyOwner.fromJson(Map<String, dynamic> json) => PropertyOwner(
  //   id: json["id"],
  //   ownerId: json["owner_id"],
  //   title: json["title"],
  //   description: json["description"],
  //   city: json["city"],
  //   address: json["address"],
  //   price: json["price"],
  //   type: typeValues.map[json["type"]]!,
  //   // images: List<String>.from(json["images"].map((x) => x)),
  //   images: json["images"] != null && (json["images"] as List).isNotEmpty
  //       ? List<String>.from(json["images"].map((x) => x))
  //       : [],
  //   status: statusValues.map[json["status"]]!,
  //   createdAt: DateTime.parse(json["created_at"]),
  //   updatedAt: DateTime.parse(json["updated_at"]),
  // );

  Map<String, dynamic> toJson() => {
    "id": id,
    "owner_id": ownerId,
    "title": title,
    "description": description,
    "city": city,
    "address": address,
    "price": price,
    "type": typeValues.reverse[type],
    "images": List<dynamic>.from(images.map((x) => x)),
    "status": statusValues.reverse[status],
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
  };
}

enum Status {
  PENDING
}

final statusValues = EnumValues({
  "pending": Status.PENDING
});

enum Type {
  APARTMENT,
  VILLA
}

final typeValues = EnumValues({
  "apartment": Type.APARTMENT,
  "villa": Type.VILLA
});

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}

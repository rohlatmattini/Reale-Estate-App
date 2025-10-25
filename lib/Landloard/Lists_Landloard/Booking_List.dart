import 'dart:convert';

BookingList bookingListFromJson(String str) => BookingList.fromJson(json.decode(str));

String bookingListToJson(BookingList data) => json.encode(data.toJson());

class BookingList {
  List<Booking> bookings;

  BookingList({
    required this.bookings,
  });

  factory BookingList.fromJson(Map<String, dynamic> json) => BookingList(
    bookings: List<Booking>.from(json["bookings"].map((x) => Booking.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "bookings": List<dynamic>.from(bookings.map((x) => x.toJson())),
  };
}

class Booking {
  int id;
  Status status;
  DateTime fromDate;
  DateTime toDate;
  ItemType itemType;
  int itemId;
  int renterId;
  Renter renter;

  Booking({
    required this.id,
    required this.status,
    required this.fromDate,
    required this.toDate,
    required this.itemType,
    required this.itemId,
    required this.renterId,
    required this.renter,
  });

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: json["id"],
    status: statusValues.map[json["status"]]!,
    fromDate: DateTime.parse(json["from_date"]),
    toDate: DateTime.parse(json["to_date"]),
    itemType: itemTypeValues.map[json["item_type"]]!,
    itemId: json["item_id"],
    renterId: json["renter_id"],
    renter: Renter.fromJson(json["renter"]),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "status": statusValues.reverse[status],
    "from_date": "${fromDate.year.toString().padLeft(4, '0')}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}",
    "to_date": "${toDate.year.toString().padLeft(4, '0')}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}",
    "item_type": itemTypeValues.reverse[itemType],
    "item_id": itemId,
    "renter_id": renterId,
    "renter": renter.toJson(),
  };
}

enum Status {
  PENDING,
  APPROVED,
  REJECTED,
  ALL,
}

final statusValues = EnumValues({
  "pending": Status.PENDING,
  "approved": Status.APPROVED,
  "rejected": Status.REJECTED
});

enum ItemType {
  VEHICLE,
  PROPERTY
}

final itemTypeValues = EnumValues({
  "vehicle": ItemType.VEHICLE,
  "property": ItemType.PROPERTY
});

class Renter {
  int id;
  String name;
  String? phone;

  Renter({
    required this.id,
    required this.name,
     this.phone,
  });

  factory Renter.fromJson(Map<String, dynamic> json) => Renter(
    id: json["id"],
    name: json["name"],
    phone: json["phone"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
    "phone": phone  ?? 'not provided',
  };
}

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}
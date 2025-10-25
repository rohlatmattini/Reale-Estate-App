class Message {
  Message({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.bookingId,
    required this.message,
    required this.createdAt,
    required this.updatedAt,
    required this.fromUser,
  });

  final int? id;
  final int? fromUserId;
  final int? toUserId;
  final dynamic bookingId;
  final String? message;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final FromUser? fromUser;

  factory Message.fromJson(Map<String, dynamic> json){
    return Message(
      id: json["id"],
      fromUserId: json["from_user_id"],
      toUserId: json["to_user_id"],
      bookingId: json["booking_id"],
      message: json["message"],
      createdAt: DateTime.tryParse(json["created_at"] ?? ""),
      updatedAt: DateTime.tryParse(json["updated_at"] ?? ""),
      fromUser: json["from_user"] == null ? null : FromUser.fromJson(json["from_user"]),
    );
  }
}

class FromUser {
  FromUser({
    required this.id,
    required this.name,
    required this.email,
    required this.emailVerifiedAt,
    required this.phone,
    required this.type,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String? name;
  final String? email;
  final dynamic emailVerifiedAt;
  final dynamic phone;
  final String? type;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory FromUser.fromJson(Map<String, dynamic> json){
    return FromUser(
      id: json["id"],
      name: json["name"],
      email: json["email"],
      emailVerifiedAt: json["email_verified_at"],
      phone: json["phone"],
      type: json["type"],
      status: json["status"],
      createdAt: DateTime.tryParse(json["created_at"] ?? ""),
      updatedAt: DateTime.tryParse(json["updated_at"] ?? ""),
    );
  }
}
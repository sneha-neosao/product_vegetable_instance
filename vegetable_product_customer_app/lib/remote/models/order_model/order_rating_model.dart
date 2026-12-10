class OrderRatingData {
  final int id;
  final int orderId;
  final int customerId;
  final double rating;
  final String review;
  final String? createdAt;

  OrderRatingData({
    required this.id,
    required this.orderId,
    required this.customerId,
    required this.rating,
    required this.review,
    this.createdAt,
  });

  factory OrderRatingData.fromJson(Map<String, dynamic> json) {
    return OrderRatingData(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      orderId: json['order_id'] is int
          ? json['order_id']
          : int.tryParse(json['order_id']?.toString() ?? '0') ?? 0,
      customerId: json['customer_id'] is int
          ? json['customer_id']
          : int.tryParse(json['customer_id']?.toString() ?? '0') ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      review: json['review']?.toString() ?? '',
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_id': orderId,
        'customer_id': customerId,
        'rating': rating,
        'review': review,
        'created_at': createdAt,
      };
}

class OrderRatingResponseModel {
  final int status;
  final String message;
  final OrderRatingData? data;

  OrderRatingResponseModel({
    required this.status,
    required this.message,
    this.data,
  });

  factory OrderRatingResponseModel.fromJson(Map<String, dynamic> json) {
    return OrderRatingResponseModel(
      status: json['status'] is int
          ? json['status']
          : int.tryParse(json['status']?.toString() ?? '0') ?? 0,
      message: json['message']?.toString() ?? '',
      data: json['data'] != null && json['data'] is Map<String, dynamic>
          ? OrderRatingData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        'data': data?.toJson(),
      };
}

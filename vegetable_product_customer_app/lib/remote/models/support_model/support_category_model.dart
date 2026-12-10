class SupportCategoryModel {
  final int id;
  final String name;
  final String applicableRole;
  final bool isOrderRelated;
  final bool isActive;
  final String createdAt;

  SupportCategoryModel({
    required this.id,
    required this.name,
    required this.applicableRole,
    required this.isOrderRelated,
    required this.isActive,
    required this.createdAt,
  });

  factory SupportCategoryModel.fromJson(Map<String, dynamic> json) {
    return SupportCategoryModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      applicableRole: json['applicable_role'] ?? 'customer',
      isOrderRelated: json['is_order_related'] ?? true,
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'applicable_role': applicableRole,
      'is_order_related': isOrderRelated,
      'is_active': isActive,
      'created_at': createdAt,
    };
  }
}

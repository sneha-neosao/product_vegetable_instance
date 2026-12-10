class SupportTicketResponseModel {
  final int id;
  final String ticketNumber;
  final String status;
  final String priority;
  final String createdAt;

  SupportTicketResponseModel({
    required this.id,
    required this.ticketNumber,
    required this.status,
    required this.priority,
    required this.createdAt,
  });

  factory SupportTicketResponseModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketResponseModel(
      id: json['id'] ?? 0,
      ticketNumber: json['ticket_number'] ?? '',
      status: json['status'] ?? '',
      priority: json['priority'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }
}

class CreateSupportTicketResponse {
  final int status;
  final String message;
  final SupportTicketResponseModel data;

  CreateSupportTicketResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory CreateSupportTicketResponse.fromJson(Map<String, dynamic> json) {
    return CreateSupportTicketResponse(
      status: json['status'] ?? 201,
      message: json['message'] ?? '',
      data: SupportTicketResponseModel.fromJson(json['data'] ?? {}),
    );
  }
}

class CreateSupportTicketParams {
  final String complaintType;
  final int? orderId;
  final int categoryId;
  final String subject;
  final String description;
  final List<String> attachmentUrls;

  CreateSupportTicketParams({
    required this.complaintType,
    this.orderId,
    required this.categoryId,
    required this.subject,
    required this.description,
    required this.attachmentUrls,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      "complaint_type": complaintType,
      "category_id": categoryId,
      "subject": subject,
      "description": description,
      "attachment_urls": attachmentUrls,
    };
    if (orderId != null) {
      map["order_id"] = orderId;
    }
    return map;
  }
}

class SupportTicketItemModel {
  final int id;
  final String ticketNumber;
  final String complaintType;
  final int categoryId;
  final String categoryName;
  final String subject;
  final String preview;
  final String status;
  final String priority;
  final int? orderId;
  final String createdAt;
  final String updatedAt;

  SupportTicketItemModel({
    required this.id,
    required this.ticketNumber,
    required this.complaintType,
    required this.categoryId,
    required this.categoryName,
    required this.subject,
    required this.preview,
    required this.status,
    required this.priority,
    this.orderId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SupportTicketItemModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketItemModel(
      id: json['id'] ?? 0,
      ticketNumber: json['ticket_number'] ?? '',
      complaintType: json['complaint_type'] ?? '',
      categoryId: json['category_id'] ?? 0,
      categoryName: json['category_name'] ?? '',
      subject: json['subject'] ?? '',
      preview: json['preview'] ?? '',
      status: json['status'] ?? 'open',
      priority: json['priority'] ?? 'normal',
      orderId: json['order_id'],
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
    );
  }
}

class SupportTicketsPaginationModel {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  SupportTicketsPaginationModel({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory SupportTicketsPaginationModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketsPaginationModel(
      total: json['total'] ?? 0,
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 10,
      totalPages: json['total_pages'] ?? 1,
    );
  }
}

class SupportTicketsListResponseModel {
  final int status;
  final String message;
  final List<SupportTicketItemModel> data;
  final SupportTicketsPaginationModel pagination;

  SupportTicketsListResponseModel({
    required this.status,
    required this.message,
    required this.data,
    required this.pagination,
  });

  factory SupportTicketsListResponseModel.fromJson(Map<String, dynamic> json) {
    var dataList = <SupportTicketItemModel>[];
    if (json['data'] is List) {
      dataList = (json['data'] as List)
          .map((e) => SupportTicketItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return SupportTicketsListResponseModel(
      status: json['status'] ?? 200,
      message: json['message'] ?? '',
      data: dataList,
      pagination: SupportTicketsPaginationModel.fromJson(json['pagination'] ?? {}),
    );
  }
}

class GetSupportTicketsParams {
  final int page;
  final int limit;

  GetSupportTicketsParams({this.page = 1, this.limit = 10});
}

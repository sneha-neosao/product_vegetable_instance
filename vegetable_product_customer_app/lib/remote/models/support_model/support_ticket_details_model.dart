import 'support_category_model.dart';

class SupportTicketOrderSummaryModel {
  final int id;
  final String uuId;
  final String orderType;
  final String orderStatus;
  final num grandTotal;
  final String paymentMode;
  final String paymentStatus;
  final String? paymentGateway;
  final String createdAt;

  SupportTicketOrderSummaryModel({
    required this.id,
    required this.uuId,
    required this.orderType,
    required this.orderStatus,
    required this.grandTotal,
    required this.paymentMode,
    required this.paymentStatus,
    this.paymentGateway,
    required this.createdAt,
  });

  factory SupportTicketOrderSummaryModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketOrderSummaryModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? '',
      orderType: json['order_type'] ?? 'food',
      orderStatus: json['order_status'] ?? '',
      grandTotal: json['grand_total'] ?? 0,
      paymentMode: json['payment_mode'] ?? '',
      paymentStatus: json['payment_status'] ?? '',
      paymentGateway: json['payment_gateway'],
      createdAt: json['created_at'] ?? '',
    );
  }
}

class SupportTicketAttachmentModel {
  final int id;
  final String fileUrl;
  final String fileType;
  final int fileSizeBytes;
  final int uploadedById;
  final String createdAt;

  SupportTicketAttachmentModel({
    required this.id,
    required this.fileUrl,
    required this.fileType,
    required this.fileSizeBytes,
    required this.uploadedById,
    required this.createdAt,
  });

  factory SupportTicketAttachmentModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketAttachmentModel(
      id: json['id'] ?? 0,
      fileUrl: json['file_url'] ?? '',
      fileType: json['file_type'] ?? 'image',
      fileSizeBytes: json['file_size_bytes'] ?? 0,
      uploadedById: json['uploaded_by_id'] ?? 0,
      createdAt: json['created_at'] ?? '',
    );
  }
}

class SupportTicketMessageModel {
  final int id;
  final String message;
  final String senderType;
  final String createdAt;
  final List<SupportTicketAttachmentModel> attachments;

  SupportTicketMessageModel({
    required this.id,
    required this.message,
    required this.senderType,
    required this.createdAt,
    required this.attachments,
  });

  factory SupportTicketMessageModel.fromJson(Map<String, dynamic> json) {
    var attList = <SupportTicketAttachmentModel>[];
    if (json['attachments'] is List) {
      attList = (json['attachments'] as List)
          .map((e) => SupportTicketAttachmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return SupportTicketMessageModel(
      id: json['id'] ?? 0,
      message: json['message'] ?? json['text'] ?? '',
      senderType: json['sender_role'] ?? json['sender_type'] ?? json['actor_role'] ?? 'customer',
      createdAt: json['created_at'] ?? '',
      attachments: attList,
    );
  }
}

class SupportTicketTimelineModel {
  final int id;
  final int actorId;
  final String actorRole;
  final String eventType;
  final String? fromState;
  final String toState;
  final Map<String, dynamic> metadata;
  final String createdAt;

  SupportTicketTimelineModel({
    required this.id,
    required this.actorId,
    required this.actorRole,
    required this.eventType,
    this.fromState,
    required this.toState,
    required this.metadata,
    required this.createdAt,
  });

  factory SupportTicketTimelineModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketTimelineModel(
      id: json['id'] ?? 0,
      actorId: json['actor_id'] ?? 0,
      actorRole: json['actor_role'] ?? 'customer',
      eventType: json['event_type'] ?? '',
      fromState: json['from_state'],
      toState: json['to_state'] ?? '',
      metadata: json['metadata'] is Map<String, dynamic> ? json['metadata'] : {},
      createdAt: json['created_at'] ?? '',
    );
  }
}

class SupportTicketDetailModel {
  final int id;
  final String ticketNumber;
  final String complaintType;
  final SupportCategoryModel? category;
  final String subject;
  final String description;
  final String status;
  final String priority;
  final int? orderId;
  final SupportTicketOrderSummaryModel? orderSummary;
  final String? publicResolution;
  final String? resolvedAt;
  final String? closedAt;
  final String? reopenDeadline;
  final bool canReopen;
  final int reopenCount;
  final String createdAt;
  final String updatedAt;
  final List<SupportTicketMessageModel> messages;
  final List<SupportTicketAttachmentModel> attachments;
  final List<SupportTicketTimelineModel> timeline;

  SupportTicketDetailModel({
    required this.id,
    required this.ticketNumber,
    required this.complaintType,
    this.category,
    required this.subject,
    required this.description,
    required this.status,
    required this.priority,
    this.orderId,
    this.orderSummary,
    this.publicResolution,
    this.resolvedAt,
    this.closedAt,
    this.reopenDeadline,
    required this.canReopen,
    required this.reopenCount,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
    required this.attachments,
    required this.timeline,
  });

  factory SupportTicketDetailModel.fromJson(Map<String, dynamic> json) {
    var msgList = <SupportTicketMessageModel>[];
    if (json['messages'] is List) {
      msgList = (json['messages'] as List).map((e) => SupportTicketMessageModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    var attList = <SupportTicketAttachmentModel>[];
    if (json['attachments'] is List) {
      attList = (json['attachments'] as List).map((e) => SupportTicketAttachmentModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    var timeList = <SupportTicketTimelineModel>[];
    if (json['timeline'] is List) {
      timeList = (json['timeline'] as List).map((e) => SupportTicketTimelineModel.fromJson(e as Map<String, dynamic>)).toList();
    }

    return SupportTicketDetailModel(
      id: json['id'] ?? 0,
      ticketNumber: json['ticket_number'] ?? '',
      complaintType: json['complaint_type'] ?? '',
      category: json['category'] != null ? SupportCategoryModel.fromJson(json['category']) : null,
      subject: json['subject'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'open',
      priority: json['priority'] ?? 'normal',
      orderId: json['order_id'],
      orderSummary: json['order_summary'] != null ? SupportTicketOrderSummaryModel.fromJson(json['order_summary']) : null,
      publicResolution: json['public_resolution'],
      resolvedAt: json['resolved_at'],
      closedAt: json['closed_at'],
      reopenDeadline: json['reopen_deadline'],
      canReopen: json['can_reopen'] ?? false,
      reopenCount: json['reopen_count'] ?? 0,
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
      messages: msgList,
      attachments: attList,
      timeline: timeList,
    );
  }
}

class SupportTicketDetailsResponseModel {
  final int status;
  final String message;
  final SupportTicketDetailModel data;

  SupportTicketDetailsResponseModel({
    required this.status,
    required this.message,
    required this.data,
  });

  factory SupportTicketDetailsResponseModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketDetailsResponseModel(
      status: json['status'] ?? 200,
      message: json['message'] ?? '',
      data: SupportTicketDetailModel.fromJson(json['data'] ?? {}),
    );
  }
}

class SupportTicketReplyDataModel {
  final int id;
  final int complaintId;
  final String message;
  final String createdAt;

  SupportTicketReplyDataModel({
    required this.id,
    required this.complaintId,
    required this.message,
    required this.createdAt,
  });

  factory SupportTicketReplyDataModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketReplyDataModel(
      id: json['id'] ?? 0,
      complaintId: json['complaint_id'] ?? 0,
      message: json['message'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }
}

class SupportTicketReplyResponseModel {
  final int status;
  final String message;
  final SupportTicketReplyDataModel data;

  SupportTicketReplyResponseModel({
    required this.status,
    required this.message,
    required this.data,
  });

  factory SupportTicketReplyResponseModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketReplyResponseModel(
      status: json['status'] ?? 201,
      message: json['message'] ?? '',
      data: SupportTicketReplyDataModel.fromJson(json['data'] ?? {}),
    );
  }
}

class SupportTicketReplyParams {
  final String ticketNumber;
  final String message;
  final List<String> attachmentUrls;

  SupportTicketReplyParams({
    required this.ticketNumber,
    required this.message,
    required this.attachmentUrls,
  });

  Map<String, dynamic> toJson() {
    return {
      "message": message,
      "attachment_urls": attachmentUrls,
    };
  }
}

class SupportTicketReopenDataModel {
  final String message;
  final String ticketNumber;
  final String status;
  final int reopenCount;

  SupportTicketReopenDataModel({
    required this.message,
    required this.ticketNumber,
    required this.status,
    required this.reopenCount,
  });

  factory SupportTicketReopenDataModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketReopenDataModel(
      message: json['message'] ?? '',
      ticketNumber: json['ticket_number'] ?? '',
      status: json['status'] ?? 'open',
      reopenCount: json['reopen_count'] ?? 0,
    );
  }
}

class SupportTicketReopenResponseModel {
  final int status;
  final String message;
  final SupportTicketReopenDataModel data;

  SupportTicketReopenResponseModel({
    required this.status,
    required this.message,
    required this.data,
  });

  factory SupportTicketReopenResponseModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketReopenResponseModel(
      status: json['status'] ?? 200,
      message: json['message'] ?? '',
      data: SupportTicketReopenDataModel.fromJson(json['data'] ?? {}),
    );
  }
}

class SupportTicketReopenParams {
  final String ticketNumber;
  final String reason;

  SupportTicketReopenParams({
    required this.ticketNumber,
    required this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      "reason": reason,
    };
  }
}

class SupportTicketCloseDataModel {
  final String message;
  final String status;

  SupportTicketCloseDataModel({
    required this.message,
    required this.status,
  });

  factory SupportTicketCloseDataModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketCloseDataModel(
      message: json['message'] ?? '',
      status: json['status'] ?? 'closed',
    );
  }
}

class SupportTicketCloseResponseModel {
  final int status;
  final String message;
  final SupportTicketCloseDataModel data;

  SupportTicketCloseResponseModel({
    required this.status,
    required this.message,
    required this.data,
  });

  factory SupportTicketCloseResponseModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketCloseResponseModel(
      status: json['status'] ?? 200,
      message: json['message'] ?? '',
      data: SupportTicketCloseDataModel.fromJson(json['data'] ?? {}),
    );
  }
}

class SupportTicketCloseParams {
  final String ticketNumber;

  SupportTicketCloseParams({required this.ticketNumber});
}

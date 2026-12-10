import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketReopenEvent extends Equatable {
  const SupportTicketReopenEvent();

  @override
  List<Object?> get props => [];
}

class PostSupportTicketReopenEvent extends SupportTicketReopenEvent {
  final SupportTicketReopenParams params;

  const PostSupportTicketReopenEvent(this.params);

  @override
  List<Object?> get props => [params];
}

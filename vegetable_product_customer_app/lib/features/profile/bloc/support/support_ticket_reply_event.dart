import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketReplyEvent extends Equatable {
  const SupportTicketReplyEvent();

  @override
  List<Object?> get props => [];
}

class PostSupportTicketReplyEvent extends SupportTicketReplyEvent {
  final SupportTicketReplyParams params;

  const PostSupportTicketReplyEvent(this.params);

  @override
  List<Object?> get props => [params];
}

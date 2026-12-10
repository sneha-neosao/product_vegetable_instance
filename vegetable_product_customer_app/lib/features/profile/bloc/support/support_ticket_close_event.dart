import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketCloseEvent extends Equatable {
  const SupportTicketCloseEvent();

  @override
  List<Object?> get props => [];
}

class PostSupportTicketCloseEvent extends SupportTicketCloseEvent {
  final SupportTicketCloseParams params;

  const PostSupportTicketCloseEvent(this.params);

  @override
  List<Object?> get props => [params];
}

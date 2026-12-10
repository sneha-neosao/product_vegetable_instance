import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketReplyState extends Equatable {
  const SupportTicketReplyState();

  @override
  List<Object?> get props => [];
}

class SupportTicketReplyInitial extends SupportTicketReplyState {}

class SupportTicketReplyLoading extends SupportTicketReplyState {}

class SupportTicketReplyLoaded extends SupportTicketReplyState {
  final SupportTicketReplyResponseModel response;

  const SupportTicketReplyLoaded(this.response);

  @override
  List<Object?> get props => [response];
}

class SupportTicketReplyError extends SupportTicketReplyState {
  final String message;

  const SupportTicketReplyError(this.message);

  @override
  List<Object?> get props => [message];
}

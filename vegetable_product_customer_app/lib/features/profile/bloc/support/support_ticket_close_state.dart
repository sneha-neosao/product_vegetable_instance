import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketCloseState extends Equatable {
  const SupportTicketCloseState();

  @override
  List<Object?> get props => [];
}

class SupportTicketCloseInitial extends SupportTicketCloseState {}

class SupportTicketCloseLoading extends SupportTicketCloseState {}

class SupportTicketCloseLoaded extends SupportTicketCloseState {
  final SupportTicketCloseResponseModel response;

  const SupportTicketCloseLoaded(this.response);

  @override
  List<Object?> get props => [response];
}

class SupportTicketCloseError extends SupportTicketCloseState {
  final String message;

  const SupportTicketCloseError(this.message);

  @override
  List<Object?> get props => [message];
}

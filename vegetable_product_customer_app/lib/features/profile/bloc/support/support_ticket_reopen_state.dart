import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketReopenState extends Equatable {
  const SupportTicketReopenState();

  @override
  List<Object?> get props => [];
}

class SupportTicketReopenInitial extends SupportTicketReopenState {}

class SupportTicketReopenLoading extends SupportTicketReopenState {}

class SupportTicketReopenLoaded extends SupportTicketReopenState {
  final SupportTicketReopenResponseModel response;

  const SupportTicketReopenLoaded(this.response);

  @override
  List<Object?> get props => [response];
}

class SupportTicketReopenError extends SupportTicketReopenState {
  final String message;

  const SupportTicketReopenError(this.message);

  @override
  List<Object?> get props => [message];
}

import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';

abstract class SupportTicketDetailsState extends Equatable {
  const SupportTicketDetailsState();

  @override
  List<Object?> get props => [];
}

class SupportTicketDetailsInitial extends SupportTicketDetailsState {}

class SupportTicketDetailsLoading extends SupportTicketDetailsState {}

class SupportTicketDetailsLoaded extends SupportTicketDetailsState {
  final SupportTicketDetailsResponseModel response;

  const SupportTicketDetailsLoaded(this.response);

  @override
  List<Object?> get props => [response];
}

class SupportTicketDetailsError extends SupportTicketDetailsState {
  final String message;

  const SupportTicketDetailsError(this.message);

  @override
  List<Object?> get props => [message];
}

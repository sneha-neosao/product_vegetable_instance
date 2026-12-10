import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';

abstract class CreateSupportTicketState extends Equatable {
  const CreateSupportTicketState();

  @override
  List<Object?> get props => [];
}

class CreateSupportTicketInitial extends CreateSupportTicketState {}

class CreateSupportTicketLoading extends CreateSupportTicketState {}

class CreateSupportTicketLoaded extends CreateSupportTicketState {
  final CreateSupportTicketResponse response;

  const CreateSupportTicketLoaded(this.response);

  @override
  List<Object?> get props => [response];
}

class CreateSupportTicketError extends CreateSupportTicketState {
  final String message;

  const CreateSupportTicketError(this.message);

  @override
  List<Object?> get props => [message];
}

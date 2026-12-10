import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';

abstract class CreateSupportTicketEvent extends Equatable {
  const CreateSupportTicketEvent();

  @override
  List<Object?> get props => [];
}

class SubmitSupportTicketEvent extends CreateSupportTicketEvent {
  final CreateSupportTicketParams params;

  const SubmitSupportTicketEvent(this.params);

  @override
  List<Object?> get props => [params];
}

import 'package:equatable/equatable.dart';

abstract class SupportTicketDetailsEvent extends Equatable {
  const SupportTicketDetailsEvent();

  @override
  List<Object?> get props => [];
}

class FetchSupportTicketDetailsEvent extends SupportTicketDetailsEvent {
  final String ticketNumber;

  const FetchSupportTicketDetailsEvent(this.ticketNumber);

  @override
  List<Object?> get props => [ticketNumber];
}

import 'package:equatable/equatable.dart';

abstract class SupportTicketsEvent extends Equatable {
  const SupportTicketsEvent();

  @override
  List<Object?> get props => [];
}

class FetchSupportTicketsEvent extends SupportTicketsEvent {
  final int page;
  final int limit;

  const FetchSupportTicketsEvent({this.page = 1, this.limit = 10});

  @override
  List<Object?> get props => [page, limit];
}

class LoadMoreSupportTicketsEvent extends SupportTicketsEvent {
  final int limit;

  const LoadMoreSupportTicketsEvent({this.limit = 10});

  @override
  List<Object?> get props => [limit];
}

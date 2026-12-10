import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';

abstract class SupportTicketsState extends Equatable {
  const SupportTicketsState();

  @override
  List<Object?> get props => [];
}

class SupportTicketsInitial extends SupportTicketsState {}

class SupportTicketsLoading extends SupportTicketsState {}

class SupportTicketsLoaded extends SupportTicketsState {
  final SupportTicketsListResponseModel response;
  final bool hasReachedMax;
  final bool isFetchingMore;

  const SupportTicketsLoaded({
    required this.response,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
  });

  SupportTicketsLoaded copyWith({
    SupportTicketsListResponseModel? response,
    bool? hasReachedMax,
    bool? isFetchingMore,
  }) {
    return SupportTicketsLoaded(
      response: response ?? this.response,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }

  @override
  List<Object?> get props => [response, hasReachedMax, isFetchingMore];
}

class SupportTicketsError extends SupportTicketsState {
  final String message;

  const SupportTicketsError(this.message);

  @override
  List<Object?> get props => [message];
}

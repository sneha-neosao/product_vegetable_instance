import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';
import 'support_tickets_event.dart';
import 'support_tickets_state.dart';

class SupportTicketsBloc extends Bloc<SupportTicketsEvent, SupportTicketsState> {
  final GetSupportTicketsUseCase getSupportTicketsUseCase;
  int _currentPage = 1;

  SupportTicketsBloc({required this.getSupportTicketsUseCase}) : super(SupportTicketsInitial()) {
    on<FetchSupportTicketsEvent>(_onFetchSupportTickets);
    on<LoadMoreSupportTicketsEvent>(_onLoadMoreSupportTickets);
  }

  Future<void> _onFetchSupportTickets(
    FetchSupportTicketsEvent event,
    Emitter<SupportTicketsState> emit,
  ) async {
    _currentPage = 1;
    emit(SupportTicketsLoading());
    final result = await getSupportTicketsUseCase(GetSupportTicketsParams(page: 1, limit: event.limit));
    result.fold(
      (failure) => emit(SupportTicketsError(failure.message)),
      (response) {
        final tickets = response.data;
        final totalPages = response.pagination.totalPages;
        final hasReachedMax = _currentPage >= totalPages || tickets.isEmpty;
        emit(SupportTicketsLoaded(
          response: response,
          hasReachedMax: hasReachedMax,
          isFetchingMore: false,
        ));
      },
    );
  }

  Future<void> _onLoadMoreSupportTickets(
    LoadMoreSupportTicketsEvent event,
    Emitter<SupportTicketsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SupportTicketsLoaded) return;
    if (currentState.hasReachedMax || currentState.isFetchingMore) return;

    emit(currentState.copyWith(isFetchingMore: true));
    final nextPage = _currentPage + 1;

    final result = await getSupportTicketsUseCase(GetSupportTicketsParams(page: nextPage, limit: event.limit));
    result.fold(
      (failure) {
        emit(currentState.copyWith(isFetchingMore: false));
      },
      (response) {
        final newTickets = response.data;
        final totalPages = response.pagination.totalPages;
        _currentPage = nextPage;
        final hasReachedMax = _currentPage >= totalPages || newTickets.isEmpty;

        final updatedTickets = [...currentState.response.data, ...newTickets];
        final updatedResponse = SupportTicketsListResponseModel(
          status: response.status,
          message: response.message,
          data: updatedTickets,
          pagination: response.pagination,
        );

        emit(SupportTicketsLoaded(
          response: updatedResponse,
          hasReachedMax: hasReachedMax,
          isFetchingMore: false,
        ));
      },
    );
  }
}

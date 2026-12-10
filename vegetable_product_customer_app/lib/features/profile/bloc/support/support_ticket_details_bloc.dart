import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import 'support_ticket_details_event.dart';
import 'support_ticket_details_state.dart';

class SupportTicketDetailsBloc extends Bloc<SupportTicketDetailsEvent, SupportTicketDetailsState> {
  final GetSupportTicketDetailsUseCase getSupportTicketDetailsUseCase;

  SupportTicketDetailsBloc({required this.getSupportTicketDetailsUseCase}) : super(SupportTicketDetailsInitial()) {
    on<FetchSupportTicketDetailsEvent>(_onFetchSupportTicketDetails);
  }

  Future<void> _onFetchSupportTicketDetails(
    FetchSupportTicketDetailsEvent event,
    Emitter<SupportTicketDetailsState> emit,
  ) async {
    emit(SupportTicketDetailsLoading());
    final result = await getSupportTicketDetailsUseCase(event.ticketNumber);
    result.fold(
      (failure) => emit(SupportTicketDetailsError(failure.message)),
      (response) => emit(SupportTicketDetailsLoaded(response)),
    );
  }
}

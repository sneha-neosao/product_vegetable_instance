import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import 'support_ticket_reopen_event.dart';
import 'support_ticket_reopen_state.dart';

class SupportTicketReopenBloc extends Bloc<SupportTicketReopenEvent, SupportTicketReopenState> {
  final ReopenSupportTicketUseCase reopenSupportTicketUseCase;

  SupportTicketReopenBloc({required this.reopenSupportTicketUseCase}) : super(SupportTicketReopenInitial()) {
    on<PostSupportTicketReopenEvent>(_onPostSupportTicketReopen);
  }

  Future<void> _onPostSupportTicketReopen(
    PostSupportTicketReopenEvent event,
    Emitter<SupportTicketReopenState> emit,
  ) async {
    emit(SupportTicketReopenLoading());
    final result = await reopenSupportTicketUseCase(event.params);
    result.fold(
      (failure) => emit(SupportTicketReopenError(failure.message)),
      (response) => emit(SupportTicketReopenLoaded(response)),
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import 'support_ticket_close_event.dart';
import 'support_ticket_close_state.dart';

class SupportTicketCloseBloc extends Bloc<SupportTicketCloseEvent, SupportTicketCloseState> {
  final CloseSupportTicketUseCase closeSupportTicketUseCase;

  SupportTicketCloseBloc({required this.closeSupportTicketUseCase}) : super(SupportTicketCloseInitial()) {
    on<PostSupportTicketCloseEvent>(_onPostSupportTicketClose);
  }

  Future<void> _onPostSupportTicketClose(
    PostSupportTicketCloseEvent event,
    Emitter<SupportTicketCloseState> emit,
  ) async {
    emit(SupportTicketCloseLoading());
    final result = await closeSupportTicketUseCase(event.params);
    result.fold(
      (failure) => emit(SupportTicketCloseError(failure.message)),
      (response) => emit(SupportTicketCloseLoaded(response)),
    );
  }
}

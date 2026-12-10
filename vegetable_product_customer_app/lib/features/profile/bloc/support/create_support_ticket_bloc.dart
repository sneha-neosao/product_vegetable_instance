import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import 'create_support_ticket_event.dart';
import 'create_support_ticket_state.dart';

class CreateSupportTicketBloc extends Bloc<CreateSupportTicketEvent, CreateSupportTicketState> {
  final CreateSupportTicketUseCase createSupportTicketUseCase;

  CreateSupportTicketBloc({required this.createSupportTicketUseCase}) : super(CreateSupportTicketInitial()) {
    on<SubmitSupportTicketEvent>(_onSubmitSupportTicket);
  }

  Future<void> _onSubmitSupportTicket(
    SubmitSupportTicketEvent event,
    Emitter<CreateSupportTicketState> emit,
  ) async {
    emit(CreateSupportTicketLoading());
    final result = await createSupportTicketUseCase(event.params);
    result.fold(
      (failure) => emit(CreateSupportTicketError(failure.message)),
      (response) => emit(CreateSupportTicketLoaded(response)),
    );
  }
}

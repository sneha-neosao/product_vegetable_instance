import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import 'support_ticket_reply_event.dart';
import 'support_ticket_reply_state.dart';

class SupportTicketReplyBloc extends Bloc<SupportTicketReplyEvent, SupportTicketReplyState> {
  final ReplyToSupportTicketUseCase replyToSupportTicketUseCase;

  SupportTicketReplyBloc({required this.replyToSupportTicketUseCase}) : super(SupportTicketReplyInitial()) {
    on<PostSupportTicketReplyEvent>(_onPostSupportTicketReply);
  }

  Future<void> _onPostSupportTicketReply(
    PostSupportTicketReplyEvent event,
    Emitter<SupportTicketReplyState> emit,
  ) async {
    emit(SupportTicketReplyLoading());
    final result = await replyToSupportTicketUseCase(event.params);
    result.fold(
      (failure) => emit(SupportTicketReplyError(failure.message)),
      (response) => emit(SupportTicketReplyLoaded(response)),
    );
  }
}

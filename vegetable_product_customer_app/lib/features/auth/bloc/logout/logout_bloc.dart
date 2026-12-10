import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/usecase/logout_usecase.dart';
import 'logout_event.dart';
import 'logout_state.dart';

class LogoutBloc extends Bloc<LogoutEvent, LogoutState> {
  final LogoutUseCase logoutUseCase;

  LogoutBloc(this.logoutUseCase) : super(LogoutInitial()) {
    on<LogoutButtonPressed>((event, emit) async {
      logger.i("🚀 LogoutBloc: Logout requested");
      emit(LogoutLoading());

      final result = await logoutUseCase(const NoParams());

      result.fold(
        (failure) {
          logger.e("❌ Logout Failed: ${failure.message}");
          emit(LogoutFailure(failure.message));
        },
        (response) {
          logger.i("✅ Logout Success: ${response.message}");
          emit(LogoutSuccess(response));
        },
      );
    });
  }
}

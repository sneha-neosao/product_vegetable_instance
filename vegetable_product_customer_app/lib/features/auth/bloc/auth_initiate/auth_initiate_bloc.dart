import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/usecase/auth_initiate_usecase.dart';
import 'auth_initiate_event.dart';
import 'auth_initiate_state.dart';

class AuthInitiateBloc extends Bloc<AuthInitiateEvent, AuthInitiateState> {
  final AuthInitiateUseCase authInitiateUseCase;

  AuthInitiateBloc(this.authInitiateUseCase) : super(AuthInitiateInitial()) {
    on<AuthInitiateRequested>((event, emit) async {
      logger.i("🚀 AuthInitiateBloc Triggered: ${event.phoneNumber}");
      emit(AuthInitiateLoading());

      final result = await authInitiateUseCase(
        AuthInitiateParams(phoneNumber: event.phoneNumber),
      );

      result.fold(
        (failure) {
          logger.e("❌ AuthInitiate Failed: ${failure.message}");
          emit(AuthInitiateFailure(failure.message));
        },
        (data) {
          logger.i(
            "✅ AuthInitiate Success: flow=${data.flow}, provider=${data.provider}",
          );
          emit(AuthInitiateSuccess(data));
        },
      );
    });
  }
}


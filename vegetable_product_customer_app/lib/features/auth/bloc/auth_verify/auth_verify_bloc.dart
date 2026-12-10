import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/usecase/auth_verify_usecase.dart';
import 'auth_verify_event.dart';
import 'auth_verify_state.dart';

class AuthVerifyBloc extends Bloc<AuthVerifyEvent, AuthVerifyState> {
  final AuthVerifyUseCase authVerifyUseCase;

  AuthVerifyBloc(this.authVerifyUseCase) : super(AuthVerifyInitial()) {
    on<AuthVerifyRequested>((event, emit) async {
      logger.i(
        "🚀 AuthVerifyBloc Triggered: idToken=${event.idToken != null ? '[PRESENT]' : 'null'}, phone=${event.phoneNumber}, otp=${event.otp}",
      );
      emit(AuthVerifyLoading());

      final result = await authVerifyUseCase(
        AuthVerifyParams(
          idToken: event.idToken,
          phoneNumber: event.phoneNumber,
          otp: event.otp,
        ),
      );

      result.fold(
        (failure) {
          logger.e("❌ AuthVerify Failed: ${failure.message}");
          emit(AuthVerifyFailure(failure.message));
        },
        (data) {
          logger.i(
            "✅ AuthVerify Success: isNewUser=${data.isNewUser}",
          );
          emit(AuthVerifySuccess(data));
        },
      );
    });
  }
}

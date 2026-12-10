import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/auth_model/auth_verify_model.dart';
import '../../../../remote/repositories/repository_impl.dart';

class AuthVerifyUseCase implements UseCase<AuthVerifyModel, AuthVerifyParams> {
  final Repository _repository;

  AuthVerifyUseCase(this._repository);

  @override
  Future<Either<Failure, AuthVerifyModel>> call(AuthVerifyParams params) async {
    return await _repository.verifyAuth(params);
  }
}

class AuthVerifyParams extends Equatable {
  final String? idToken;
  final String? phoneNumber;
  final String? otp;

  const AuthVerifyParams({
    this.idToken,
    this.phoneNumber,
    this.otp,
  });

  @override
  List<Object?> get props => [idToken, phoneNumber, otp];
}

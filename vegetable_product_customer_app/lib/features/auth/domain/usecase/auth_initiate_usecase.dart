import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/auth_model/auth_initiate_model.dart';
import '../../../../remote/repositories/repository_impl.dart';

class AuthInitiateUseCase implements UseCase<AuthInitiateModel, AuthInitiateParams> {
  final Repository _repository;

  AuthInitiateUseCase(this._repository);

  @override
  Future<Either<Failure, AuthInitiateModel>> call(AuthInitiateParams params) async {
    return await _repository.initiateAuth(params);
  }
}

class AuthInitiateParams extends Equatable {
  final String phoneNumber;

  const AuthInitiateParams({required this.phoneNumber});

  @override
  List<Object?> get props => [phoneNumber];
}


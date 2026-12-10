import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/auth_model/register_model.dart';

class RegisterUseCase implements UseCase<RegisterModel, RegisterParams> {
  final Repository _repository;

  RegisterUseCase(this._repository);

  @override
  Future<Either<Failure, RegisterModel>> call(RegisterParams params) async {
    return await _repository.register(params);
  }
}

class RegisterParams extends Equatable {
  final String name;
  final String email;
  final String mobile;

  const RegisterParams({
    required this.name,
    required this.email,
    required this.mobile,
  });

  @override
  List<Object?> get props => [name, email, mobile];
}

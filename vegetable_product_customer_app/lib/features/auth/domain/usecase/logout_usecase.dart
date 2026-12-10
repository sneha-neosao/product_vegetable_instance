import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/auth_model/logout_model.dart';
import '../../../../remote/repositories/repository_impl.dart';

class LogoutUseCase implements UseCase<LogoutModel, NoParams> {
  final Repository _repository;

  LogoutUseCase(this._repository);

  @override
  Future<Either<Failure, LogoutModel>> call(NoParams params) async {
    return await _repository.logout();
  }
}

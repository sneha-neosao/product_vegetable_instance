import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/auth_model/sendOtp_model.dart';

class SendOtpUseCase implements UseCase<SendOtpModel, SendOtpParams> {
  final Repository _repository;

  SendOtpUseCase(this._repository);

  @override
  Future<Either<Failure, SendOtpModel>> call(SendOtpParams params) async {
    return await _repository.sendOtp(params);
  }
}

class SendOtpParams extends Equatable {
  final String mobile;

  const SendOtpParams({required this.mobile});

  @override
  List<Object?> get props => [mobile];
}

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/auth_model/verifyOtp_model.dart';

class VerifyOtpUseCase implements UseCase<VerifyOtpModel, VerifyOtpParams> {
  final Repository _repository;

  VerifyOtpUseCase(this._repository);

  @override
  Future<Either<Failure, VerifyOtpModel>> call(VerifyOtpParams params) async {
    return await _repository.verifyOtp(params);
  }
}

class VerifyOtpParams extends Equatable {
  final String mobile;
  final String otp;

  const VerifyOtpParams({required this.mobile, required this.otp});

  @override
  List<Object?> get props => [mobile, otp];
}

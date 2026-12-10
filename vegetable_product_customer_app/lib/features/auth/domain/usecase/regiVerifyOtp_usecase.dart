import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/auth_model/regiVerifyOtp_model.dart';

class RegiVerifyOtpUseCase implements UseCase<RegiVerifyOtpModel, RegiVerifyOtpParams> {
  final Repository _repository;

  RegiVerifyOtpUseCase(this._repository);

  @override
  Future<Either<Failure, RegiVerifyOtpModel>> call(RegiVerifyOtpParams params) async {
    return await _repository.regiVerifyOtp(params);
  }
}

class RegiVerifyOtpParams extends Equatable {
  final String mobile;
  final String otp;

  const RegiVerifyOtpParams({required this.mobile, required this.otp});

  @override
  List<Object?> get props => [mobile, otp];
}

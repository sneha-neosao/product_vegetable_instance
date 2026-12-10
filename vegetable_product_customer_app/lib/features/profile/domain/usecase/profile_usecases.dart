import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/profile_model/profile_model.dart';

class GetProfileUseCase implements UseCase<ProfileResponseModel, NoParams> {
  final Repository _repository;

  GetProfileUseCase(this._repository);

  @override
  Future<Either<Failure, ProfileResponseModel>> call(NoParams params) async {
    return await _repository.getProfile(params);
  }
}

class UpdateProfileUseCase implements UseCase<ProfileModel, UpdateProfileParams> {
  final Repository _repository;

  UpdateProfileUseCase(this._repository);

  @override
  Future<Either<Failure, ProfileModel>> call(UpdateProfileParams params) async {
    return await _repository.updateProfile(params);
  }
}

class UpdateProfileParams extends Equatable {
  final String name;
  final String email;
  final String contact;
  final String? alternateNumber;
  final File? profileImage;

  const UpdateProfileParams({
    required this.name,
    required this.email,
    required this.contact,
    this.alternateNumber,
    this.profileImage,
  });

  @override
  List<Object?> get props => [name, email, contact, alternateNumber, profileImage];
}

class DeleteAccountUseCase implements UseCase<String, NoParams> {
  final Repository _repository;

  DeleteAccountUseCase(this._repository);

  @override
  Future<Either<Failure, String>> call(NoParams params) async {
    return await _repository.deleteAccount(params);
  }
}

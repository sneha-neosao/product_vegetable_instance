import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';

class GetAddressListUseCase implements UseCase<AddressListResponse, NoParams> {
  final Repository _repository;

  GetAddressListUseCase(this._repository);

  @override
  Future<Either<Failure, AddressListResponse>> call(NoParams params) async {
    return await _repository.getAddressList(params);
  }
}

class AddAddressUseCase implements UseCase<AddressModel, AddAddressParams> {
  final Repository _repository;

  AddAddressUseCase(this._repository);

  @override
  Future<Either<Failure, AddressModel>> call(AddAddressParams params) async {
    return await _repository.addAddress(params);
  }
}

class AddAddressParams extends Equatable {
  final AddressModel address;

  const AddAddressParams({required this.address});

  @override
  List<Object?> get props => [address];
}

class UpdateAddressUseCase implements UseCase<AddressModel, UpdateAddressParams> {
  final Repository _repository;

  UpdateAddressUseCase(this._repository);

  @override
  Future<Either<Failure, AddressModel>> call(UpdateAddressParams params) async {
    return await _repository.updateAddress(params);
  }
}

class UpdateAddressParams extends Equatable {
  final String uuId;
  final AddressModel address;

  const UpdateAddressParams({required this.uuId, required this.address});

  @override
  List<Object?> get props => [uuId, address];
}

class DeleteAddressUseCase implements UseCase<String, DeleteAddressParams> {
  final Repository _repository;

  DeleteAddressUseCase(this._repository);

  @override
  Future<Either<Failure, String>> call(DeleteAddressParams params) async {
    return await _repository.deleteAddress(params);
  }
}

class DeleteAddressParams extends Equatable {
  final String uuId;

  const DeleteAddressParams({required this.uuId});

  @override
  List<Object?> get props => [uuId];
}

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_details_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_item_details_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart';

class GetVendorListUseCase
    implements UseCase<VendorListResponse, GetVendorListParams> {
  final Repository _repository;

  GetVendorListUseCase(this._repository);

  @override
  Future<Either<Failure, VendorListResponse>> call(
      GetVendorListParams params) async {
    return await _repository.getVendorList(params);
  }
}

class GetVendorListParams extends Equatable {
  final int limit;
  final int page;
  final int vendorId;
  final double? lat;
  final double? lng;
  final String? sortBy;
  final String? foodType;

  const GetVendorListParams({
    required this.limit,
    required this.page,
    required this.vendorId,
    this.lat,
    this.lng,
    this.sortBy,
    this.foodType,
  });

  @override
  List<Object?> get props =>
      [limit, page, vendorId, lat, lng, sortBy, foodType];
}

class GetVendorDetailsUseCase
    implements UseCase<VendorDetailsResponse, GetVendorDetailsParams> {
  final Repository _repository;

  GetVendorDetailsUseCase(this._repository);

  @override
  Future<Either<Failure, VendorDetailsResponse>> call(
      GetVendorDetailsParams params) async {
    return await _repository.getVendorDetails(params);
  }
}

class GetVendorDetailsParams extends Equatable {
  final int vendorId;
  final double? lat;
  final double? lng;
  final String? sortBy;

  const GetVendorDetailsParams({
    required this.vendorId,
    this.lat,
    this.lng,
    this.sortBy,
  });

  @override
  List<Object?> get props => [vendorId, lat, lng, sortBy];
}

class GetVendorItemDetailsUseCase
    implements UseCase<VendorItemDetailsResponse, GetVendorItemDetailsParams> {
  final Repository _repository;

  GetVendorItemDetailsUseCase(this._repository);

  @override
  Future<Either<Failure, VendorItemDetailsResponse>> call(
      GetVendorItemDetailsParams params) async {
    return await _repository.getVendorItemDetails(params);
  }
}

class GetVendorItemDetailsParams extends Equatable {
  final int vendorItemId;
  final double? lat;
  final double? lng;

  const GetVendorItemDetailsParams({
    required this.vendorItemId,
    this.lat,
    this.lng,
  });

  @override
  List<Object?> get props => [vendorItemId, lat, lng];
}

class GetVendorFiltersUseCase
    implements UseCase<VendorFiltersResponse, GetVendorFiltersParams> {
  final Repository _repository;

  GetVendorFiltersUseCase(this._repository);

  @override
  Future<Either<Failure, VendorFiltersResponse>> call(
      GetVendorFiltersParams params) async {
    return await _repository.getVendorFilters(params);
  }
}

class GetVendorFiltersParams extends Equatable {
  final int vendorId;

  const GetVendorFiltersParams({required this.vendorId});

  @override
  List<Object?> get props => [vendorId];
}

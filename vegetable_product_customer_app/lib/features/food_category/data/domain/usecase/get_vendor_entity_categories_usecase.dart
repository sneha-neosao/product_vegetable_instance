import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_entity_category_model.dart';

class GetVendorEntityCategoriesUseCase
    implements UseCase<VendorEntityCategoryResponse, GetVendorEntityCategoriesParams> {
  final Repository _repository;

  GetVendorEntityCategoriesUseCase(this._repository);

  @override
  Future<Either<Failure, VendorEntityCategoryResponse>> call(
      GetVendorEntityCategoriesParams params) async {
    return await _repository.fetchVendorEntityCategories(params);
  }
}

class GetVendorEntityCategoriesParams extends Equatable {
  final double? lat;
  final double? lng;
  final String? entityCategoryUuid;
  final String? sortBy;
  final String? foodType;

  const GetVendorEntityCategoriesParams({
    this.lat,
    this.lng,
    this.entityCategoryUuid,
    this.sortBy,
    this.foodType,
  });

  @override
  List<Object?> get props => [lat, lng, entityCategoryUuid, sortBy, foodType];
}

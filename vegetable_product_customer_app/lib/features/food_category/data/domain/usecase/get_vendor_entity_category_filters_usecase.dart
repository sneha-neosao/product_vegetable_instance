import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_entity_category_model.dart';

class GetVendorEntityCategoryFiltersUseCase
    implements UseCase<VendorEntityCategoryFilterResponse, NoParams> {
  final Repository _repository;

  GetVendorEntityCategoryFiltersUseCase(this._repository);

  @override
  Future<Either<Failure, VendorEntityCategoryFilterResponse>> call(
      NoParams params) async {
    return await _repository.fetchVendorEntityCategoryFilters(params);
  }
}

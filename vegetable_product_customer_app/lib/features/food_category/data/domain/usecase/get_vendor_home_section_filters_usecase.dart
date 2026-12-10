import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_home_section_model.dart';

class GetVendorHomeSectionFiltersUseCase
    implements UseCase<VendorHomeSectionFiltersResponse, NoParams> {
  final Repository _repository;

  GetVendorHomeSectionFiltersUseCase(this._repository);

  @override
  Future<Either<Failure, VendorHomeSectionFiltersResponse>> call(
      NoParams params) async {
    return await _repository.fetchVendorHomeSectionFilters(params);
  }
}

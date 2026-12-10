import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_home_section_model.dart';

class GetVendorHomeSectionsUseCase
    implements UseCase<VendorHomeSectionResponse, GetVendorHomeSectionsParams> {
  final Repository _repository;

  GetVendorHomeSectionsUseCase(this._repository);

  @override
  Future<Either<Failure, VendorHomeSectionResponse>> call(
      GetVendorHomeSectionsParams params) async {
    return await _repository.fetchVendorHomeSections(params);
  }
}

class GetVendorHomeSectionsParams extends Equatable {
  final double lat;
  final double lng;
  final String? sortBy;
  final String? foodType;

  const GetVendorHomeSectionsParams({
    required this.lat,
    required this.lng,
    this.sortBy,
    this.foodType,
  });

  @override
  List<Object?> get props => [lat, lng, sortBy, foodType];
}

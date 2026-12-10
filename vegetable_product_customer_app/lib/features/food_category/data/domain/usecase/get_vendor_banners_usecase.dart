import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_banner_model.dart';

class GetVendorBannersUseCase
    implements UseCase<VendorBannerListResponse, GetVendorBannersParams> {
  final Repository _repository;

  GetVendorBannersUseCase(this._repository);

  @override
  Future<Either<Failure, VendorBannerListResponse>> call(
      GetVendorBannersParams params) async {
    return await _repository.fetchVendorBanners(params);
  }
}

class GetVendorBannersParams extends Equatable {
  final double? lat;
  final double? lng;

  const GetVendorBannersParams({this.lat, this.lng});

  @override
  List<Object?> get props => [lat, lng];
}

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart';

class SearchWebVendorsUseCase
    implements UseCase<WebVendorSearchResponse, SearchWebVendorsParams> {
  final Repository _repository;

  SearchWebVendorsUseCase(this._repository);

  @override
  Future<Either<Failure, WebVendorSearchResponse>> call(
      SearchWebVendorsParams params) async {
    return await _repository.searchWebVendors(params);
  }
}

class SearchWebVendorsParams extends Equatable {
  final int page;
  final int limit;
  final String query;
  final double? lat;
  final double? lng;

  const SearchWebVendorsParams({
    required this.page,
    required this.limit,
    required this.query,
    this.lat,
    this.lng,
  });

  @override
  List<Object?> get props => [page, limit, query, lat, lng];
}

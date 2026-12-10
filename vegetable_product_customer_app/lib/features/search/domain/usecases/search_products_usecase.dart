import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/product_model/grocery_search_response_model.dart';

class SearchProductsUseCase
    implements UseCase<GrocerySearchResponse, SearchProductsParams> {
  final Repository _repository;

  SearchProductsUseCase(this._repository);

  @override
  Future<Either<Failure, GrocerySearchResponse>> call(
      SearchProductsParams params) async {
    return await _repository.searchProducts(params);
  }
}

class SearchProductsParams extends Equatable {
  final String query;
  final double? lat;
  final double? lng;
  final int? page;
  final int? limit;

  const SearchProductsParams({
    required this.query,
    this.lat,
    this.lng,
    this.page,
    this.limit,
  });

  @override
  List<Object?> get props => [query, lat, lng, page, limit];
}

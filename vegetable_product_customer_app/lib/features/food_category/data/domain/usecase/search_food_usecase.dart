import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/usecase/usecase.dart';
import '../../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/food_search_response_model.dart';

class SearchFoodUseCase
    implements UseCase<FoodSearchResponseModel, FoodSearchParams> {
  final Repository _repository;

  SearchFoodUseCase(this._repository);

  @override
  Future<Either<Failure, FoodSearchResponseModel>> call(
      FoodSearchParams params) async {
    return await _repository.searchFoodAndRestaurants(params);
  }
}

class FoodSearchParams extends Equatable {
  final String query;
  final double lat;
  final double lng;
  final int page;
  final int limit;
  final int itemLimit;

  const FoodSearchParams({
    required this.query,
    required this.lat,
    required this.lng,
    this.page = 1,
    this.limit = 10,
    this.itemLimit = 10,
  });

  @override
  List<Object?> get props => [query, lat, lng, page, limit, itemLimit];
}

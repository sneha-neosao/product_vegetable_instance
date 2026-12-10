import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/category_model/grocery_category_model.dart';

class GetGroceryCategoriesUseCase
    implements UseCase<GroceryCategoryResponse, GetGroceryCategoriesParams> {
  final Repository _repository;

  GetGroceryCategoriesUseCase(this._repository);

  @override
  Future<Either<Failure, GroceryCategoryResponse>> call(
      GetGroceryCategoriesParams params) async {
    return await _repository.fetchGroceryCategories(params);
  }
}

class GetGroceryCategoriesParams extends Equatable {
  final int page;
  final int limit;
  final String? mainCategorySlug;

  const GetGroceryCategoriesParams({
    required this.page,
    required this.limit,
    this.mainCategorySlug,
  });

  @override
  List<Object?> get props => [page, limit, mainCategorySlug];
}

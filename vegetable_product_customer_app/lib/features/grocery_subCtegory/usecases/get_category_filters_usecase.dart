import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vegetable_product_app/core/errors/failures.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/category_model/category_filters_model.dart';

class GetCategoryFiltersUseCase
    implements UseCase<CategoryFiltersResponse, GetCategoryFiltersParams> {
  final Repository _repository;

  GetCategoryFiltersUseCase(this._repository);

  @override
  Future<Either<Failure, CategoryFiltersResponse>> call(
      GetCategoryFiltersParams params) async {
    return await _repository.fetchCategoryFilters(params);
  }
}

class GetCategoryFiltersParams extends Equatable {
  final String categorySlug;

  const GetCategoryFiltersParams({required this.categorySlug});

  @override
  List<Object?> get props => [categorySlug];
}

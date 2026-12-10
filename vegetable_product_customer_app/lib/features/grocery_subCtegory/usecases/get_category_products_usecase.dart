import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vegetable_product_app/core/errors/failures.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';

class GetCategoryProductsUseCase
    implements UseCase<CategoryProductsResponse, GetCategoryProductsParams> {
  final Repository _repository;

  GetCategoryProductsUseCase(this._repository);

  @override
  Future<Either<Failure, CategoryProductsResponse>> call(
      GetCategoryProductsParams params) async {
    return await _repository.fetchCategoryProducts(params);
  }
}

class GetCategoryProductsParams extends Equatable {
  final double lat;
  final double lng;
  final String? categorySlug;
  final String? subCategoryUuId;
  final String? tagUuId;
  final String? sortBy;
  final int? page;
  final int? limit;

  const GetCategoryProductsParams({
    required this.lat,
    required this.lng,
    this.categorySlug,
    this.subCategoryUuId,
    this.tagUuId,
    this.sortBy,
    this.page,
    this.limit,
  });

  @override
  List<Object?> get props => [
        lat,
        lng,
        categorySlug,
        subCategoryUuId,
        tagUuId,
        sortBy,
        page,
        limit,
      ];
}

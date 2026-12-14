import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vegetable_product_app/core/errors/failures.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/remote/models/category_model/tag_products_model.dart';
import 'package:vegetable_product_app/remote/repositories/repository_impl.dart';

class GetTagProductsUseCase
    implements UseCase<HomeTagProductsResponse, GetTagProductsParams> {
  final Repository _repository;

  GetTagProductsUseCase(this._repository);

  @override
  Future<Either<Failure, HomeTagProductsResponse>> call(
    GetTagProductsParams params,
  ) {
    return _repository.fetchTagProducts(params);
  }
}

class GetTagProductsParams extends Equatable {
  final double lat;
  final double lng;
  final int productsPerTag;
  final String? tagSlug;
  final String? q;

  const GetTagProductsParams({
    required this.lat,
    required this.lng,
    this.productsPerTag = 10,
    this.tagSlug,
    this.q,
  });

  @override
  List<Object?> get props => [lat, lng, productsPerTag, tagSlug, q];
}

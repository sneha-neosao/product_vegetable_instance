import 'package:equatable/equatable.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/product_model/product_details_model.dart';

class ProductDetailsUseCase {
  final Repository _repository;

  ProductDetailsUseCase(this._repository);

  Future<ProductDetailsModel> call(ProductDetailsParams params) async {
    return await _repository.getProductDetails(params);
  }
}

class ProductDetailsParams extends Equatable {
  final String slug;
  final double? lat;
  final double? lng;

  const ProductDetailsParams({
    required this.slug,
    this.lat,
    this.lng,
  });

  @override
  List<Object?> get props => [slug, lat, lng];
}

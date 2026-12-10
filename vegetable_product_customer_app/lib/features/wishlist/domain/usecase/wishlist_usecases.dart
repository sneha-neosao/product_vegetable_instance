import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/wishlist_model/wishlist_model.dart';

class ToggleWishlistUseCase implements UseCase<WishlistToggleResponse, ToggleWishlistParams> {
  final Repository _repository;

  ToggleWishlistUseCase(this._repository);

  @override
  Future<Either<Failure, WishlistToggleResponse>> call(ToggleWishlistParams params) async {
    return await _repository.toggleWishlist(params);
  }
}

class ToggleWishlistParams extends Equatable {
  final int? productId;
  final int? productVariantId;

  const ToggleWishlistParams({this.productId, this.productVariantId});

  @override
  List<Object?> get props => [productId, productVariantId];
}

class GetWishlistUseCase implements UseCase<List<WishlistItemModel>, NoParams> {
  final Repository _repository;

  GetWishlistUseCase(this._repository);

  @override
  Future<Either<Failure, List<WishlistItemModel>>> call(NoParams params) async {
    return await _repository.getWishlist(params);
  }
}

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/order_model/food_rating_model.dart';

class SubmitFoodVendorRatingUseCase implements UseCase<void, SubmitFoodVendorRatingParams> {
  final Repository _repository;

  SubmitFoodVendorRatingUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(SubmitFoodVendorRatingParams params) async {
    return await _repository.submitFoodVendorRating(params);
  }
}

class SubmitFoodVendorRatingParams extends Equatable {
  final String orderUuId;
  final double rating;
  final String review;

  const SubmitFoodVendorRatingParams({
    required this.orderUuId,
    required this.rating,
    required this.review,
  });

  @override
  List<Object?> get props => [orderUuId, rating, review];
}

class SubmitFoodItemRatingsUseCase implements UseCase<void, SubmitFoodItemRatingsParams> {
  final Repository _repository;

  SubmitFoodItemRatingsUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(SubmitFoodItemRatingsParams params) async {
    return await _repository.submitFoodItemRatings(params);
  }
}

class SubmitFoodItemRatingsParams extends Equatable {
  final String orderUuId;
  final List<FoodProductRatingModel> ratings;

  const SubmitFoodItemRatingsParams({
    required this.orderUuId,
    required this.ratings,
  });

  @override
  List<Object?> get props => [orderUuId, ratings];
}

class SubmitFoodDeliveryRatingUseCase implements UseCase<void, SubmitFoodDeliveryRatingParams> {
  final Repository _repository;

  SubmitFoodDeliveryRatingUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(SubmitFoodDeliveryRatingParams params) async {
    return await _repository.submitFoodDeliveryRating(params);
  }
}

class SubmitFoodDeliveryRatingParams extends Equatable {
  final String orderUuId;
  final double rating;
  final String review;

  const SubmitFoodDeliveryRatingParams({
    required this.orderUuId,
    required this.rating,
    required this.review,
  });

  @override
  List<Object?> get props => [orderUuId, rating, review];
}

class FetchFoodOrderRatingsUseCase implements UseCase<FoodOrderRatingsResponseModel, FetchFoodOrderRatingsParams> {
  final Repository _repository;

  FetchFoodOrderRatingsUseCase(this._repository);

  @override
  Future<Either<Failure, FoodOrderRatingsResponseModel>> call(FetchFoodOrderRatingsParams params) async {
    return await _repository.fetchFoodOrderRatings(params);
  }
}

class FetchFoodOrderRatingsParams extends Equatable {
  final String orderUuId;

  const FetchFoodOrderRatingsParams({required this.orderUuId});

  @override
  List<Object?> get props => [orderUuId];
}

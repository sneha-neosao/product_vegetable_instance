import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/order_model/food_rating_model.dart';
import 'package:vegetable_product_app/remote/models/order_model/order_model.dart';
import 'package:vegetable_product_app/remote/models/order_model/order_rating_model.dart';
import 'package:vegetable_product_app/remote/models/profile_model/rating_model.dart';

class GetOrdersListUseCase implements UseCase<OrderListResponse, NoParams> {
  final Repository _repository;

  GetOrdersListUseCase(this._repository);

  @override
  Future<Either<Failure, OrderListResponse>> call(NoParams params) async {
    return await _repository.getOrdersList(params);
  }
}

class GetOrderDetailsUseCase implements UseCase<OrderDetailsModel, GetOrderDetailsParams> {
  final Repository _repository;

  GetOrderDetailsUseCase(this._repository);

  @override
  Future<Either<Failure, OrderDetailsModel>> call(GetOrderDetailsParams params) async {
    return await _repository.getOrderDetails(params);
  }
}

class GetOrderDetailsParams extends Equatable {
  final String uuId;

  const GetOrderDetailsParams({required this.uuId});

  @override
  List<Object?> get props => [uuId];
}

class CancelOrderUseCase implements UseCase<CancelOrderResponseModel, CancelOrderParams> {
  final Repository _repository;

  CancelOrderUseCase(this._repository);

  @override
  Future<Either<Failure, CancelOrderResponseModel>> call(CancelOrderParams params) async {
    return await _repository.cancelOrder(params);
  }
}

class CancelOrderParams extends Equatable {
  final String uuId;
  final String note;

  const CancelOrderParams({required this.uuId, required this.note});

  @override
  List<Object?> get props => [uuId, note];
}

class SubmitProductRatingsUseCase implements UseCase<void, SubmitProductRatingsParams> {
  final Repository _repository;

  SubmitProductRatingsUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(SubmitProductRatingsParams params) async {
    return await _repository.submitProductRatings(params);
  }
}

class SubmitProductRatingsParams extends Equatable {
  final String orderUuId;
  final List<ProductRatingModel> ratings;

  const SubmitProductRatingsParams({
    required this.orderUuId,
    required this.ratings,
  });

  @override
  List<Object?> get props => [orderUuId, ratings];
}

class SubmitDeliveryRatingUseCase implements UseCase<void, SubmitDeliveryRatingParams> {
  final Repository _repository;

  SubmitDeliveryRatingUseCase(this._repository);

  @override
  Future<Either<Failure, void>> call(SubmitDeliveryRatingParams params) async {
    return await _repository.submitDeliveryRating(params);
  }
}

class SubmitDeliveryRatingParams extends Equatable {
  final String orderUuId;
  final double rating;
  final String review;

  const SubmitDeliveryRatingParams({
    required this.orderUuId,
    required this.rating,
    required this.review,
  });

  @override
  List<Object?> get props => [orderUuId, rating, review];
}

class FetchOrderRatingsUseCase implements UseCase<OrderRatingsResponseModel, FetchOrderRatingsParams> {
  final Repository _repository;

  FetchOrderRatingsUseCase(this._repository);

  @override
  Future<Either<Failure, OrderRatingsResponseModel>> call(FetchOrderRatingsParams params) async {
    return await _repository.fetchOrderRatings(params);
  }
}

class FetchOrderRatingsParams extends Equatable {
  final String orderUuId;

  const FetchOrderRatingsParams({required this.orderUuId});

  @override
  List<Object?> get props => [orderUuId];
}

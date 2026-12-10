import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/order_model/order_rating_model.dart';

class SubmitOrderRatingUseCase implements UseCase<OrderRatingResponseModel, SubmitOrderRatingParams> {
  final Repository _repository;

  SubmitOrderRatingUseCase(this._repository);

  @override
  Future<Either<Failure, OrderRatingResponseModel>> call(SubmitOrderRatingParams params) async {
    return await _repository.submitOrderRating(params);
  }
}

class SubmitOrderRatingParams extends Equatable {
  final String orderUuId;
  final double rating;
  final String review;
  final bool isFood;

  const SubmitOrderRatingParams({
    required this.orderUuId,
    required this.rating,
    required this.review,
    this.isFood = false,
  });

  @override
  List<Object?> get props => [orderUuId, rating, review, isFood];
}

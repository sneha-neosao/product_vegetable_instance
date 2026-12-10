import 'package:equatable/equatable.dart';
import 'package:vegetable_product_app/remote/models/order_model/order_rating_model.dart';

abstract class OrderRatingState extends Equatable {
  const OrderRatingState();

  @override
  List<Object?> get props => [];
}

class OrderRatingInitial extends OrderRatingState {}

class OrderRatingSubmitting extends OrderRatingState {}

class OrderRatingSuccess extends OrderRatingState {
  final OrderRatingResponseModel response;
  final String orderUuId;
  final double rating;

  const OrderRatingSuccess({
    required this.response,
    required this.orderUuId,
    required this.rating,
  });

  @override
  List<Object?> get props => [response, orderUuId, rating];
}

class OrderRatingError extends OrderRatingState {
  final String message;

  const OrderRatingError(this.message);

  @override
  List<Object?> get props => [message];
}

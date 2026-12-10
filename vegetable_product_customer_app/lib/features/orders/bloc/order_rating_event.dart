import 'package:equatable/equatable.dart';

abstract class OrderRatingEvent extends Equatable {
  const OrderRatingEvent();

  @override
  List<Object?> get props => [];
}

class SubmitOrderRatingEvent extends OrderRatingEvent {
  final String orderUuId;
  final double rating;
  final String review;
  final bool isFood;

  const SubmitOrderRatingEvent({
    required this.orderUuId,
    required this.rating,
    required this.review,
    this.isFood = false,
  });

  @override
  List<Object?> get props => [orderUuId, rating, review, isFood];
}

class ResetOrderRatingStateEvent extends OrderRatingEvent {}

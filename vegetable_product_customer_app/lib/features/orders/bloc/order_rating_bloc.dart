import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/usecase/order_rating_usecase.dart';
import 'order_rating_event.dart';
import 'order_rating_state.dart';

class OrderRatingBloc extends Bloc<OrderRatingEvent, OrderRatingState> {
  final SubmitOrderRatingUseCase submitOrderRatingUseCase;

  OrderRatingBloc({required this.submitOrderRatingUseCase})
      : super(OrderRatingInitial()) {
    on<SubmitOrderRatingEvent>(_onSubmitOrderRating);
    on<ResetOrderRatingStateEvent>((event, emit) => emit(OrderRatingInitial()));
  }

  Future<void> _onSubmitOrderRating(
    SubmitOrderRatingEvent event,
    Emitter<OrderRatingState> emit,
  ) async {
    emit(OrderRatingSubmitting());

    final result = await submitOrderRatingUseCase(
      SubmitOrderRatingParams(
        orderUuId: event.orderUuId,
        rating: event.rating,
        review: event.review,
        isFood: event.isFood,
      ),
    );

    result.fold(
      (failure) => emit(OrderRatingError(failure.message)),
      (response) => emit(
        OrderRatingSuccess(
          response: response,
          orderUuId: event.orderUuId,
          rating: event.rating,
        ),
      ),
    );
  }
}

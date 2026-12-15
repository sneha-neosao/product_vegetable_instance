import 'package:vegetable_product_app/remote/models/category_model/slider_model.dart';

abstract class SlidersState {
  const SlidersState();
}

class SlidersInitial extends SlidersState {
  const SlidersInitial();
}

class SlidersLoading extends SlidersState {
  const SlidersLoading();
}

class SlidersLoaded extends SlidersState {
  final SliderListResponse response;

  const SlidersLoaded(this.response);
}

class SlidersError extends SlidersState {
  final String message;

  const SlidersError(this.message);
}

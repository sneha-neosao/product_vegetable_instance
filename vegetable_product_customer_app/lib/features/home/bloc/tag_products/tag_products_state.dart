import 'package:vegetable_product_app/remote/models/category_model/tag_products_model.dart';

abstract class HomeTagProductsState {
  const HomeTagProductsState();
}

class HomeTagProductsInitial extends HomeTagProductsState {
  const HomeTagProductsInitial();
}

class HomeTagProductsLoading extends HomeTagProductsState {
  const HomeTagProductsLoading();
}

class HomeTagProductsLoaded extends HomeTagProductsState {
  final HomeTagProductsResponse response;

  const HomeTagProductsLoaded(this.response);
}

class HomeTagProductsError extends HomeTagProductsState {
  final String message;

  const HomeTagProductsError(this.message);
}

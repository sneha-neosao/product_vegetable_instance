import 'package:vegetable_product_app/remote/models/vendor_model/food_search_response_model.dart';

abstract class FoodItemSearchState {
  const FoodItemSearchState();
}

class FoodItemSearchInitial extends FoodItemSearchState {
  const FoodItemSearchInitial();
}

class FoodItemSearchLoading extends FoodItemSearchState {
  const FoodItemSearchLoading();
}

class FoodItemSearchLoaded extends FoodItemSearchState {
  final List<FoodSearchEntity> results;
  final FoodSearchPagination? pagination;
  final String query;
  final bool hasReachedMax;
  final bool isPaginating;

  const FoodItemSearchLoaded({
    required this.results,
    this.pagination,
    required this.query,
    this.hasReachedMax = false,
    this.isPaginating = false,
  });

  FoodItemSearchLoaded copyWith({
    List<FoodSearchEntity>? results,
    FoodSearchPagination? pagination,
    String? query,
    bool? hasReachedMax,
    bool? isPaginating,
  }) {
    return FoodItemSearchLoaded(
      results: results ?? this.results,
      pagination: pagination ?? this.pagination,
      query: query ?? this.query,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isPaginating: isPaginating ?? this.isPaginating,
    );
  }
}

class FoodItemSearchError extends FoodItemSearchState {
  final String message;

  const FoodItemSearchError(this.message);
}

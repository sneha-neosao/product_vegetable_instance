import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart';

abstract class FoodSearchState {
  const FoodSearchState();
}

class FoodSearchInitial extends FoodSearchState {
  const FoodSearchInitial();
}

class FoodSearchLoading extends FoodSearchState {
  const FoodSearchLoading();
}

class FoodSearchLoaded extends FoodSearchState {
  final List<WebVendorData> vendors;
  final WebVendorPagination? pagination;
  final String query;
  final bool hasReachedMax;
  final bool isPaginating;

  const FoodSearchLoaded({
    required this.vendors,
    this.pagination,
    required this.query,
    this.hasReachedMax = false,
    this.isPaginating = false,
  });

  FoodSearchLoaded copyWith({
    List<WebVendorData>? vendors,
    WebVendorPagination? pagination,
    String? query,
    bool? hasReachedMax,
    bool? isPaginating,
  }) {
    return FoodSearchLoaded(
      vendors: vendors ?? this.vendors,
      pagination: pagination ?? this.pagination,
      query: query ?? this.query,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isPaginating: isPaginating ?? this.isPaginating,
    );
  }
}

class FoodSearchError extends FoodSearchState {
  final String message;

  const FoodSearchError(this.message);
}

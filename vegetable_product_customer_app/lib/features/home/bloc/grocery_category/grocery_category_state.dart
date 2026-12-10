import 'package:equatable/equatable.dart';
import 'package:vegetable_product_app/remote/models/category_model/grocery_category_model.dart';

abstract class GroceryCategoryState extends Equatable {
  const GroceryCategoryState();

  @override
  List<Object?> get props => [];
}

class GroceryCategoryInitial extends GroceryCategoryState {
  const GroceryCategoryInitial();
}

class GroceryCategoryLoading extends GroceryCategoryState {
  const GroceryCategoryLoading();
}

class GroceryCategoryLoaded extends GroceryCategoryState {
  final List<GroceryCategoryModel> categories;
  final String? mainCategorySlug;
  final bool hasMore;
  final bool isLoadingMore;
  final int currentPage;
  final int totalPages;

  const GroceryCategoryLoaded(
    this.categories, {
    this.mainCategorySlug,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.currentPage = 1,
    this.totalPages = 1,
  });

  GroceryCategoryLoaded copyWith({
    List<GroceryCategoryModel>? categories,
    String? mainCategorySlug,
    bool? hasMore,
    bool? isLoadingMore,
    int? currentPage,
    int? totalPages,
  }) {
    return GroceryCategoryLoaded(
      categories ?? this.categories,
      mainCategorySlug: mainCategorySlug ?? this.mainCategorySlug,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
    );
  }

  @override
  List<Object?> get props => [
        categories,
        mainCategorySlug,
        hasMore,
        isLoadingMore,
        currentPage,
        totalPages,
      ];
}

class GroceryCategoryEmpty extends GroceryCategoryState {
  const GroceryCategoryEmpty();
}

class GroceryCategoryError extends GroceryCategoryState {
  final String message;

  const GroceryCategoryError(this.message);

  @override
  List<Object?> get props => [message];
}

import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/category_filters_model.dart';

abstract class CategoryProductsState {}

class CategoryProductsInitial extends CategoryProductsState {}

class CategoryProductsLoading extends CategoryProductsState {}

class CategoryProductsLoaded extends CategoryProductsState {
  final CategoryProductsResponse categoryProductsResponse;
  final CategoryFiltersResponse categoryFiltersResponse;
  final List<SubCategoryModel> subCategories;
  final String? selectedSubCategoryUuId;
  final String? selectedTagUuId;
  final String? selectedSortBy;
  final bool isProductsLoading;
  final String? productsErrorMessage;
  final int currentPage;
  final int totalPages;
  final bool isLoadingMore;

  CategoryProductsLoaded({
    required this.categoryProductsResponse,
    required this.categoryFiltersResponse,
    this.subCategories = const [],
    this.selectedSubCategoryUuId,
    this.selectedTagUuId,
    this.selectedSortBy,
    this.isProductsLoading = false,
    this.productsErrorMessage,
    this.currentPage = 1,
    this.totalPages = 1,
    this.isLoadingMore = false,
  });

  bool get hasMorePages => currentPage < totalPages;

  CategoryProductsLoaded copyWith({
    CategoryProductsResponse? categoryProductsResponse,
    CategoryFiltersResponse? categoryFiltersResponse,
    List<SubCategoryModel>? subCategories,
    String? selectedSubCategoryUuId,
    bool clearSubCategory = false,
    String? selectedTagUuId,
    bool clearTag = false,
    String? selectedSortBy,
    bool clearSortBy = false,
    bool? isProductsLoading,
    String? productsErrorMessage,
    bool clearProductsErrorMessage = false,
    int? currentPage,
    int? totalPages,
    bool? isLoadingMore,
  }) {
    return CategoryProductsLoaded(
      categoryProductsResponse: categoryProductsResponse ?? this.categoryProductsResponse,
      categoryFiltersResponse: categoryFiltersResponse ?? this.categoryFiltersResponse,
      subCategories: subCategories ?? this.subCategories,
      selectedSubCategoryUuId: clearSubCategory ? null : (selectedSubCategoryUuId ?? this.selectedSubCategoryUuId),
      selectedTagUuId: clearTag ? null : (selectedTagUuId ?? this.selectedTagUuId),
      selectedSortBy: clearSortBy ? null : (selectedSortBy ?? this.selectedSortBy),
      isProductsLoading: isProductsLoading ?? this.isProductsLoading,
      productsErrorMessage: clearProductsErrorMessage ? null : (productsErrorMessage ?? this.productsErrorMessage),
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class CategoryProductsError extends CategoryProductsState {
  final String message;

  CategoryProductsError(this.message);
}

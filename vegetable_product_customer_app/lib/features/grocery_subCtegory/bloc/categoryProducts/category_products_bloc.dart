import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/logger.dart';

import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/category_filters_model.dart';

import '../../usecases/get_category_products_usecase.dart';
import '../../usecases/get_category_filters_usecase.dart';
import '../../usecases/get_sub_categories_by_category_usecase.dart';
import 'category_products_event.dart';
import 'category_products_state.dart';

class CategoryProductsBloc
    extends Bloc<CategoryProductsEvent, CategoryProductsState> {
  final GetCategoryProductsUseCase getCategoryProductsUseCase;
  final GetCategoryFiltersUseCase getCategoryFiltersUseCase;
  final GetSubCategoriesByCategoryUseCase? getSubCategoriesByCategoryUseCase;

  String? _currentCategorySlug;
  double? _currentLat;
  double? _currentLng;

  CategoryProductsBloc({
    required this.getCategoryProductsUseCase,
    required this.getCategoryFiltersUseCase,
    this.getSubCategoriesByCategoryUseCase,
  }) : super(CategoryProductsInitial()) {
    on<FetchProductsAndFiltersEvent>(_onFetchProductsAndFilters);
    on<FilterSubCategoryChangedEvent>(_onFilterSubCategoryChanged);
    on<FilterTagChangedEvent>(_onFilterTagChanged);
    on<FilterSortChangedEvent>(_onFilterSortChanged);
    on<RetryCategoryProductsEvent>(_onRetryCategoryProducts);
    on<LoadMoreCategoryProductsEvent>(_onLoadMoreCategoryProducts);
  }

  bool _isAllSubCategory(
    String? subCategoryUuid,
    List<SubCategoryModel> subCategories,
    List<FilterOption> filterSubCategories,
  ) {
    if (subCategoryUuid == null || subCategoryUuid.isEmpty) return true;

    for (final subCategory in subCategories) {
      if (subCategory.uuId == subCategoryUuid) {
        final name = subCategory.subCategoryName?.trim().toLowerCase();
        final slug = subCategory.slug?.trim().toLowerCase();
        return name == 'all' || slug == 'all';
      }
    }

    for (final subCategory in filterSubCategories) {
      if (subCategory.key == subCategoryUuid) {
        final label = subCategory.label?.trim().toLowerCase();
        return label == 'all';
      }
    }

    return false;
  }

  String? _subCategoryUuidForApi(
    String? subCategoryUuid,
    CategoryProductsLoaded? state,
  ) {
    if (subCategoryUuid == null || subCategoryUuid.isEmpty) return null;
    if (state == null) return subCategoryUuid;

    final filterSubCategories =
        state.categoryFiltersResponse.data?.subCategories ?? [];
    if (_isAllSubCategory(
      subCategoryUuid,
      state.subCategories,
      filterSubCategories,
    )) {
      return null;
    }
    return subCategoryUuid;
  }

  void _onFetchProductsAndFilters(
    FetchProductsAndFiltersEvent event,
    Emitter<CategoryProductsState> emit,
  ) async {
    _currentCategorySlug = event.categorySlug;
    _currentLat = event.lat;
    _currentLng = event.lng;

    emit(CategoryProductsLoading());

    List<SubCategoryModel> subCategoriesList = [];
    if (getSubCategoriesByCategoryUseCase != null) {
      final subCatsResult = await getSubCategoriesByCategoryUseCase!(
        event.categorySlug,
      );
      subCatsResult.fold(
        (failure) =>
            logger.w("⚠️ SubCategoriesByCategory warning: ${failure.message}"),
        (data) => subCategoriesList = data,
      );
    }

    final filtersResult = await getCategoryFiltersUseCase.call(
      GetCategoryFiltersParams(categorySlug: event.categorySlug),
    );

    await filtersResult.fold(
      (failure) async {
        final err = failure.message;
        logger.e("📦 CategoryFilters error: $err");
        emit(CategoryProductsError(err));
      },
      (filtersData) async {
        final filterSubCategories = filtersData.data?.subCategories ?? [];
        final initialSubCategoryUuId = subCategoriesList.isNotEmpty
            ? subCategoriesList.first.uuId
            : filterSubCategories.isNotEmpty
            ? filterSubCategories.first.key
            : null;
        final initialSubCategoryUuidForApi =
            _isAllSubCategory(
              initialSubCategoryUuId,
              subCategoriesList,
              filterSubCategories,
            )
            ? null
            : initialSubCategoryUuId;
        final productsResult = await getCategoryProductsUseCase.call(
          GetCategoryProductsParams(
            lat: event.lat,
            lng: event.lng,
            categorySlug: event.categorySlug,
            subCategoryUuId: initialSubCategoryUuidForApi,
            page: 1,
            limit: 10,
          ),
        );

        productsResult.fold(
          (failure) {
            final msg = failure.message;
            logger.e("📦 CategoryProducts error: $msg");
            emit(
              CategoryProductsLoaded(
                categoryProductsResponse: CategoryProductsResponse(
                  status: 300,
                  message: msg,
                  products: [],
                ),
                categoryFiltersResponse: filtersData,
                subCategories: subCategoriesList,
                selectedSubCategoryUuId: initialSubCategoryUuId,
                selectedTagUuId: null,
                selectedSortBy: null,
                isProductsLoading: false,
                productsErrorMessage: msg,
                currentPage: 1,
                totalPages: 1,
                isLoadingMore: false,
              ),
            );
          },
          (productsData) {
            final pagination = productsData.pagination;
            emit(
              CategoryProductsLoaded(
                categoryProductsResponse: productsData,
                categoryFiltersResponse: filtersData,
                subCategories: subCategoriesList,
                selectedSubCategoryUuId: initialSubCategoryUuId,
                selectedTagUuId: null,
                selectedSortBy: null,
                isProductsLoading: false,
                currentPage: pagination?.currentPage ?? 1,
                totalPages: pagination?.totalPages ?? 1,
                isLoadingMore: false,
              ),
            );
          },
        );
      },
    );
  }

  void _onFilterSubCategoryChanged(
    FilterSubCategoryChangedEvent event,
    Emitter<CategoryProductsState> emit,
  ) async {
    final currentState = state;
    if (currentState is CategoryProductsLoaded) {
      final newSubCategoryUuId = event.subCategoryUuId;
      final updatedState = currentState.copyWith(
        selectedSubCategoryUuId: newSubCategoryUuId,
        clearSubCategory: newSubCategoryUuId == null,
        clearProductsErrorMessage: true,
        isProductsLoading: true,
      );
      emit(updatedState);

      await _fetchProductsOnly(emit, updatedState);
    }
  }

  void _onFilterTagChanged(
    FilterTagChangedEvent event,
    Emitter<CategoryProductsState> emit,
  ) async {
    final currentState = state;
    if (currentState is CategoryProductsLoaded) {
      final newTagUuId = event.tagUuId;
      final updatedState = currentState.copyWith(
        selectedTagUuId: newTagUuId,
        clearTag: newTagUuId == null,
        clearProductsErrorMessage: true,
        isProductsLoading: true,
      );
      emit(updatedState);

      await _fetchProductsOnly(emit, updatedState);
    }
  }

  void _onFilterSortChanged(
    FilterSortChangedEvent event,
    Emitter<CategoryProductsState> emit,
  ) async {
    final currentState = state;
    if (currentState is CategoryProductsLoaded) {
      final newSortBy = event.sortBy;
      final updatedState = currentState.copyWith(
        selectedSortBy: newSortBy,
        clearSortBy: newSortBy == null,
        clearProductsErrorMessage: true,
        isProductsLoading: true,
      );
      emit(updatedState);

      await _fetchProductsOnly(emit, updatedState);
    }
  }

  void _onRetryCategoryProducts(
    RetryCategoryProductsEvent event,
    Emitter<CategoryProductsState> emit,
  ) async {
    final currentState = state;
    if (currentState is CategoryProductsLoaded) {
      final updatedState = currentState.copyWith(
        clearProductsErrorMessage: true,
        isProductsLoading: true,
      );
      emit(updatedState);

      await _fetchProductsOnly(emit, updatedState);
    }
  }

  void _onLoadMoreCategoryProducts(
    LoadMoreCategoryProductsEvent event,
    Emitter<CategoryProductsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! CategoryProductsLoaded) return;
    if (currentState.isLoadingMore || currentState.isProductsLoading) return;
    if (currentState.currentPage >= currentState.totalPages) {
      logger.d(
        '🛑 Stop pagination: currentPage (${currentState.currentPage}) >= totalPages (${currentState.totalPages})',
      );
      return;
    }
    if (_currentLat == null || _currentLng == null) return;

    final nextPage = currentState.currentPage + 1;
    logger.i(
      '🔄 Loading more products: page $nextPage of ${currentState.totalPages}',
    );
    emit(currentState.copyWith(isLoadingMore: true));

    final String? subId = currentState.selectedSubCategoryUuId;
    final String? tagId = currentState.selectedTagUuId;
    final String? sort = currentState.selectedSortBy;
    final String? subCategoryUuidToSend = _subCategoryUuidForApi(
      subId,
      currentState,
    );

    final result = await getCategoryProductsUseCase.call(
      GetCategoryProductsParams(
        lat: _currentLat!,
        lng: _currentLng!,
        categorySlug: _currentCategorySlug,
        subCategoryUuId: subCategoryUuidToSend,
        tagUuId: tagId,
        sortBy: sort,
        page: nextPage,
        limit: 10,
      ),
    );

    result.fold(
      (failure) {
        logger.e('❌ Failed to load more products: ${failure.message}');
        final latestState = state;
        if (latestState is CategoryProductsLoaded) {
          emit(latestState.copyWith(isLoadingMore: false));
        }
      },
      (newData) {
        final latestState = state;
        if (latestState is CategoryProductsLoaded) {
          final existingProducts =
              latestState.categoryProductsResponse.products ?? [];
          final newProducts = newData.products ?? [];
          final mergedProducts = [...existingProducts, ...newProducts];

          final pagination = newData.pagination;
          final updatedResponse = latestState.categoryProductsResponse.copyWith(
            products: mergedProducts,
            pagination: pagination,
          );

          emit(
            latestState.copyWith(
              categoryProductsResponse: updatedResponse,
              currentPage: pagination?.currentPage ?? nextPage,
              totalPages: pagination?.totalPages ?? latestState.totalPages,
              isLoadingMore: false,
            ),
          );
        }
      },
    );
  }

  Future<void> _fetchProductsOnly(
    Emitter<CategoryProductsState> emit,
    CategoryProductsLoaded currentState,
  ) async {
    if (_currentLat == null || _currentLng == null) {
      return;
    }

    final String? subId = currentState.selectedSubCategoryUuId;
    final String? tagId = currentState.selectedTagUuId;
    final String? sort = currentState.selectedSortBy;

    // The "All" subcategory represents the whole category and must not be sent
    // as a subcategory filter.
    final String? subCategoryUuidToSend = _subCategoryUuidForApi(
      subId,
      currentState,
    );

    final result = await getCategoryProductsUseCase.call(
      GetCategoryProductsParams(
        lat: _currentLat!,
        lng: _currentLng!,
        categorySlug: _currentCategorySlug,
        subCategoryUuId: subCategoryUuidToSend,
        tagUuId: tagId,
        sortBy: sort,
        page: 1,
        limit: 10,
      ),
    );

    result.fold(
      (failure) {
        final msg = failure.message;
        logger.e("📦 CategoryProducts filter error: $msg");
        final latestState = state;
        if (latestState is CategoryProductsLoaded) {
          emit(
            latestState.copyWith(
              productsErrorMessage: msg,
              categoryProductsResponse: CategoryProductsResponse(
                status: 300,
                message: msg,
                products: [],
              ),
              isProductsLoading: false,
              currentPage: 1,
              totalPages: 1,
              isLoadingMore: false,
            ),
          );
        } else {
          emit(CategoryProductsError(msg));
        }
      },
      (newData) {
        final latestState = state;
        if (latestState is CategoryProductsLoaded) {
          final pagination = newData.pagination;
          emit(
            latestState.copyWith(
              categoryProductsResponse: newData,
              clearProductsErrorMessage: true,
              isProductsLoading: false,
              currentPage: pagination?.currentPage ?? 1,
              totalPages: pagination?.totalPages ?? 1,
              isLoadingMore: false,
            ),
          );
        }
      },
    );
  }
}

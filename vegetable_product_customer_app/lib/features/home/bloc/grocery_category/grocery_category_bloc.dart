import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import 'package:vegetable_product_app/remote/models/category_model/grocery_category_model.dart';
import '../../domain/usecase/get_grocery_categories_usecase.dart';
import 'grocery_category_event.dart';
import 'grocery_category_state.dart';

class GroceryCategoryBloc extends Bloc<GroceryCategoryEvent, GroceryCategoryState> {
  final GetGroceryCategoriesUseCase getGroceryCategoriesUseCase;

  GroceryCategoryBloc({required this.getGroceryCategoriesUseCase})
      : super(const GroceryCategoryInitial()) {
    on<FetchGroceryCategoriesEvent>(_onFetchGroceryCategories);
    on<LoadMoreGroceryCategoriesEvent>(_onLoadMoreGroceryCategories);
  }

  Future<void> _onFetchGroceryCategories(
    FetchGroceryCategoriesEvent event,
    Emitter<GroceryCategoryState> emit,
  ) async {
    if (state is! GroceryCategoryLoaded) {
      emit(const GroceryCategoryLoading());
    }

    final result = await getGroceryCategoriesUseCase(
      GetGroceryCategoriesParams(
        page: event.page,
        limit: event.limit,
        mainCategorySlug: event.mainCategorySlug,
      ),
    );

    result.fold(
      (failure) {
        if (state is! GroceryCategoryLoaded) {
          emit(GroceryCategoryError(failure.message));
        }
      },
      (response) {
        final categories = response.data ?? [];
        if (categories.isEmpty) {
          emit(const GroceryCategoryEmpty());
        } else {
          final pagination = response.pagination;
          final currentPage = pagination?.currentPage ?? event.page;
          final totalPages = pagination?.totalPages ?? 1;
          final hasMore = currentPage < totalPages;

          emit(GroceryCategoryLoaded(
            categories,
            mainCategorySlug: event.mainCategorySlug,
            hasMore: hasMore,
            isLoadingMore: false,
            currentPage: currentPage,
            totalPages: totalPages,
          ));
        }
      },
    );
  }

  Future<void> _onLoadMoreGroceryCategories(
    LoadMoreGroceryCategoriesEvent event,
    Emitter<GroceryCategoryState> emit,
  ) async {
    final currentState = state;
    if (currentState is! GroceryCategoryLoaded) return;
    if (!currentState.hasMore || currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final nextPage = currentState.currentPage + 1;
    final result = await getGroceryCategoriesUseCase(
      GetGroceryCategoriesParams(
        page: nextPage,
        limit: 10,
        mainCategorySlug: currentState.mainCategorySlug,
      ),
    );

    result.fold(
      (failure) {
        logger.e('Failed to load more grocery categories: ${failure.message}');
        emit(currentState.copyWith(isLoadingMore: false));
      },
      (response) {
        final newCategories = response.data ?? [];
        final updatedList = List<GroceryCategoryModel>.from(currentState.categories)
          ..addAll(newCategories);
        final pagination = response.pagination;
        final currentPage = pagination?.currentPage ?? nextPage;
        final totalPages = pagination?.totalPages ?? currentState.totalPages;
        final hasMore = currentPage < totalPages;

        emit(currentState.copyWith(
          categories: updatedList,
          hasMore: hasMore,
          isLoadingMore: false,
          currentPage: currentPage,
          totalPages: totalPages,
        ));
      },
    );
  }
}

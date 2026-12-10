import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/usecase/get_entity_categories_usecase.dart';
import 'entity_category_event.dart';
import 'entity_category_state.dart';
import 'package:vegetable_product_app/remote/models/category_model/entity_category_model.dart';

class EntityCategoryBloc extends Bloc<EntityCategoryEvent, EntityCategoryState> {
  final GetEntityCategoriesUseCase getEntityCategoriesUseCase;

  EntityCategoryBloc({required this.getEntityCategoriesUseCase})
      : super(const EntityCategoryInitial()) {
    on<FetchEntityCategoriesEvent>(_onFetchEntityCategories);
    on<LoadMoreEntityCategoriesEvent>(_onLoadMoreEntityCategories);
  }

  Future<void> _onFetchEntityCategories(
    FetchEntityCategoriesEvent event,
    Emitter<EntityCategoryState> emit,
  ) async {
    emit(const EntityCategoryLoading());

    final result = await getEntityCategoriesUseCase(
      GetEntityCategoriesParams(page: event.page, limit: event.limit),
    );

    result.fold(
      (failure) {
        emit(EntityCategoryError(failure.message));
      },
      (response) {
        final categories = response.data ?? [];
        if (categories.isEmpty) {
          emit(const EntityCategoryEmpty());
        } else {
          final pagination = response.pagination;
          final currentPage = pagination?.currentPage ?? event.page;
          final totalPages = pagination?.totalPages ?? 1;
          final hasMore = currentPage < totalPages;
          emit(EntityCategoryLoaded(
            categories,
            hasMore: hasMore,
            isLoadingMore: false,
            currentPage: currentPage,
            totalPages: totalPages,
          ));
        }
      },
    );
  }

  Future<void> _onLoadMoreEntityCategories(
    LoadMoreEntityCategoriesEvent event,
    Emitter<EntityCategoryState> emit,
  ) async {
    final currentState = state;
    if (currentState is! EntityCategoryLoaded) return;
    if (!currentState.hasMore || currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final nextPage = currentState.currentPage + 1;
    final result = await getEntityCategoriesUseCase(
      GetEntityCategoriesParams(page: nextPage, limit: 10),
    );

    result.fold(
      (failure) {
        logger.e('Failed to load more entity categories: ${failure.message}');
        emit(currentState.copyWith(isLoadingMore: false));
      },
      (response) {
        final newCategories = response.data ?? [];
        final updatedList = List<EntityCategoryModel>.from(currentState.categories)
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

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/domain/usecase/search_food_usecase.dart';
import 'food_item_search_event.dart';
import 'food_item_search_state.dart';

class FoodItemSearchBloc extends Bloc<FoodItemSearchEvent, FoodItemSearchState> {
  final SearchFoodUseCase searchFoodUseCase;
  int _currentPage = 1;

  FoodItemSearchBloc({required this.searchFoodUseCase})
      : super(const FoodItemSearchInitial()) {
    on<PerformFoodItemSearchEvent>(_onPerformSearch);
    on<LoadMoreFoodItemSearchEvent>(_onLoadMore);
    on<ClearFoodItemSearchEvent>(_onClear);
  }

  Future<void> _onPerformSearch(
    PerformFoodItemSearchEvent event,
    Emitter<FoodItemSearchState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) {
      _currentPage = 1;
      emit(const FoodItemSearchInitial());
      return;
    }

    _currentPage = 1;
    emit(const FoodItemSearchLoading());

    final result = await searchFoodUseCase(
      FoodSearchParams(
        query: query,
        lat: event.lat,
        lng: event.lng,
        page: event.page,
        limit: event.limit,
        itemLimit: event.itemLimit,
      ),
    );

    result.fold(
      (failure) => emit(FoodItemSearchError(failure.message)),
      (response) {
        final results = response.data ?? [];
        final pagination = response.pagination;
        final totalPages = pagination?.totalPages ?? 1;
        final hasReachedMax = _currentPage >= totalPages || results.isEmpty;

        emit(
          FoodItemSearchLoaded(
            results: results,
            pagination: pagination,
            query: query,
            hasReachedMax: hasReachedMax,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMore(
    LoadMoreFoodItemSearchEvent event,
    Emitter<FoodItemSearchState> emit,
  ) async {
    final currentState = state;
    if (currentState is! FoodItemSearchLoaded) return;
    if (currentState.hasReachedMax || currentState.isPaginating) return;

    emit(currentState.copyWith(isPaginating: true));
    final nextPage = _currentPage + 1;

    final result = await searchFoodUseCase(
      FoodSearchParams(
        query: currentState.query,
        lat: event.lat,
        lng: event.lng,
        page: nextPage,
        limit: 10,
        itemLimit: 10,
      ),
    );

    result.fold(
      (failure) {
        emit(currentState.copyWith(isPaginating: false));
      },
      (response) {
        final newResults = response.data ?? [];
        final pagination = response.pagination;
        final totalPages = pagination?.totalPages ?? nextPage;
        _currentPage = nextPage;
        final hasReachedMax = _currentPage >= totalPages || newResults.isEmpty;

        emit(
          currentState.copyWith(
            results: [...currentState.results, ...newResults],
            pagination: pagination,
            hasReachedMax: hasReachedMax,
            isPaginating: false,
          ),
        );
      },
    );
  }

  void _onClear(
    ClearFoodItemSearchEvent event,
    Emitter<FoodItemSearchState> emit,
  ) {
    _currentPage = 1;
    emit(const FoodItemSearchInitial());
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/injector_conf.dart';
import '../../data/domain/usecase/search_food_usecase.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart';
import 'food_search_event.dart';
import 'food_search_state.dart';

class FoodSearchBloc extends Bloc<FoodSearchEvent, FoodSearchState> {
  final SearchFoodUseCase searchFoodUseCase;
  int _currentPage = 1;

  FoodSearchBloc({SearchFoodUseCase? searchFoodUseCase})
      : searchFoodUseCase = searchFoodUseCase ?? getIt<SearchFoodUseCase>(),
        super(const FoodSearchInitial()) {
    on<FoodSearchQueryChangedEvent>(_onQueryChanged);
    on<FoodSearchLoadMoreEvent>(_onLoadMore);
    on<FoodSearchClearEvent>(_onClear);
  }

  Future<void> _onQueryChanged(
    FoodSearchQueryChangedEvent event,
    Emitter<FoodSearchState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) {
      _currentPage = 1;
      emit(const FoodSearchInitial());
      return;
    }

    _currentPage = 1;
    emit(const FoodSearchLoading());

    final result = await searchFoodUseCase(
      FoodSearchParams(
        query: query,
        lat: event.lat ?? 0.0,
        lng: event.lng ?? 0.0,
        page: 1,
        limit: 10,
        itemLimit: 10,
      ),
    );

    result.fold(
      (failure) => emit(FoodSearchError(failure.message)),
      (response) {
        final rawData = response.data?.map((e) => e.toJson()).toList() ?? [];
        final vendors = rawData
            .map((e) => WebVendorData.fromJson(e as Map<String, dynamic>))
            .toList();
        final pagination = response.pagination != null
            ? WebVendorPagination.fromJson(response.pagination!.toJson())
            : null;
        final totalPages = pagination?.totalPages ?? 1;
        final hasReachedMax = _currentPage >= totalPages || vendors.isEmpty;

        emit(
          FoodSearchLoaded(
            vendors: vendors,
            pagination: pagination,
            query: query,
            hasReachedMax: hasReachedMax,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMore(
    FoodSearchLoadMoreEvent event,
    Emitter<FoodSearchState> emit,
  ) async {
    final currentState = state;
    if (currentState is! FoodSearchLoaded) return;
    if (currentState.hasReachedMax || currentState.isPaginating) return;

    emit(currentState.copyWith(isPaginating: true));
    final nextPage = _currentPage + 1;

    final result = await searchFoodUseCase(
      FoodSearchParams(
        query: currentState.query,
        lat: event.lat ?? 0.0,
        lng: event.lng ?? 0.0,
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
        final rawData = response.data?.map((e) => e.toJson()).toList() ?? [];
        final newVendors = rawData
            .map((e) => WebVendorData.fromJson(e as Map<String, dynamic>))
            .toList();
        final pagination = response.pagination != null
            ? WebVendorPagination.fromJson(response.pagination!.toJson())
            : null;
        final totalPages = pagination?.totalPages ?? nextPage;
        _currentPage = nextPage;
        final hasReachedMax = _currentPage >= totalPages || newVendors.isEmpty;

        emit(
          currentState.copyWith(
            vendors: [...currentState.vendors, ...newVendors],
            pagination: pagination,
            hasReachedMax: hasReachedMax,
            isPaginating: false,
          ),
        );
      },
    );
  }

  void _onClear(
    FoodSearchClearEvent event,
    Emitter<FoodSearchState> emit,
  ) {
    _currentPage = 1;
    emit(const FoodSearchInitial());
  }
}

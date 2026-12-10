import 'dart:async';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/remote/models/address_model/places_model.dart';
import 'package:vegetable_product_app/features/address/domain/usecase/places_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class PlacesEvent {}

class SearchPlacesEvent extends PlacesEvent {
  final String query;
  SearchPlacesEvent(this.query);
}

class SelectPlaceEvent extends PlacesEvent {
  final String placeId;
  SelectPlaceEvent(this.placeId);
}

class ClearSuggestionsEvent extends PlacesEvent {}

abstract class PlacesState {}

class PlacesInitial extends PlacesState {}

class PlacesLoading extends PlacesState {}

class PlacesSuggested extends PlacesState {
  final List<PlacesSuggestion> suggestions;
  PlacesSuggested(this.suggestions);
}

class PlaceSelected extends PlacesState {
  final PlaceDetails details;
  PlaceSelected(this.details);
}

class PlacesError extends PlacesState {
  final String message;
  PlacesError(this.message);
}

class PlacesBloc extends Bloc<PlacesEvent, PlacesState> {
  final SearchPlacesUseCase searchPlacesUseCase;
  final GetPlaceDetailsUseCase getPlaceDetailsUseCase;

  Timer? _debounce;
  static const _debounceDuration = Duration(milliseconds: 350);

  PlacesBloc({
    required this.searchPlacesUseCase,
    required this.getPlaceDetailsUseCase,
  }) : super(PlacesInitial()) {
    on<SearchPlacesEvent>(_onSearch);
    on<SelectPlaceEvent>(_onSelect);
    on<ClearSuggestionsEvent>(_onClear);
  }

  Future<void> _onSearch(
    SearchPlacesEvent event,
    Emitter<PlacesState> emit,
  ) async {
    _debounce?.cancel();

    final query = event.query.trim();
    if (query.isEmpty) {
      emit(PlacesInitial());
      return;
    }

    emit(PlacesLoading());

    final completer = Completer<void>();
    _debounce = Timer(_debounceDuration, () => completer.complete());
    await completer.future;

    if (isClosed) return;

    logger.i('🗺️ PlacesBloc: Searching for "$query"');

    final result = await searchPlacesUseCase(SearchPlacesParams(query: query));
    result.fold(
      (failure) {
        logger.e('🗺️ PlacesBloc SearchError: ${failure.message}');
        emit(PlacesError(failure.message));
      },
      (suggestions) {
        logger.i('🗺️ PlacesBloc: ${suggestions.length} suggestions returned');
        emit(PlacesSuggested(suggestions));
      },
    );
  }

  Future<void> _onSelect(
    SelectPlaceEvent event,
    Emitter<PlacesState> emit,
  ) async {
    _debounce?.cancel();
    emit(PlacesLoading());

    logger.i('🗺️ PlacesBloc: Fetching details for placeId ${event.placeId}');

    final result = await getPlaceDetailsUseCase(GetPlaceDetailsParams(placeId: event.placeId));
    result.fold(
      (failure) {
        logger.e('🗺️ PlacesBloc SelectError: ${failure.message}');
        emit(PlacesError(failure.message));
      },
      (details) {
        logger.i(
          '🗺️ PlacesBloc: Place selected — ${details.formattedAddress}',
        );
        emit(PlaceSelected(details));
      },
    );
  }

  void _onClear(ClearSuggestionsEvent event, Emitter<PlacesState> emit) {
    _debounce?.cancel();
    emit(PlacesInitial());
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}

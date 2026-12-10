import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import '../../../../remote/models/category_model/homePage_model.dart';
import '../../domain/usecase/get_home_sections_usecase.dart';
import 'home_sections_event.dart';
import 'home_sections_state.dart';

class HomeSectionsBloc extends Bloc<HomeSectionsEvent, HomeSectionsState> {
  final GetHomeSectionsUseCase getHomeSectionsUseCase;
  double? _lastLat;
  double? _lastLng;

  HomeSectionsBloc(this.getHomeSectionsUseCase) : super(HomeSectionsInitial()) {
    on<FetchHomeSectionsEvent>(_onFetchHomeSections);
    on<LoadMoreHomeSectionsEvent>(_onLoadMoreHomeSections);
    on<RefreshHomeSectionsEvent>(_onRefreshHomeSections);
  }

  Future<void> _onFetchHomeSections(
    FetchHomeSectionsEvent event,
    Emitter<HomeSectionsState> emit,
  ) async {
    emit(HomeSectionsLoading());
    final effectiveLat = event.lat ?? event.latitude;
    final effectiveLng = event.lng ?? event.longitude;
    if (effectiveLat != null) _lastLat = effectiveLat;
    if (effectiveLng != null) _lastLng = effectiveLng;

    logger.i(
        '🏷️ HomeSectionsBloc: Fetching sections for tab slug=${event.homeTabSlug}, page=${event.page}, lat=$_lastLat, lng=$_lastLng');

    final result = await getHomeSectionsUseCase(
      GetHomeSectionsParams(
        homeTabSlug: event.homeTabSlug,
        page: event.page,
        limit: event.limit,
        includeEmpty: event.includeEmpty,
        lat: _lastLat,
        lng: _lastLng,
        latitude: _lastLat,
        longitude: _lastLng,
      ),
    );

    result.fold(
      (failure) {
        logger.e('❌ HomeSectionsBloc ERROR: ${failure.message}');
        emit(HomeSectionsError(failure.message));
      },
      (response) {
        final sections = List<HomeSectionModel>.from(response.data);
        sections.sort((a, b) => (a.priority ?? 0).compareTo(b.priority ?? 0));
        final pagination = response.pagination;
        final hasMore = pagination != null && pagination.currentPage < pagination.totalPages;

        logger.i('✅ HomeSectionsBloc: Fetched ${sections.length} sections for tab ${event.homeTabSlug}');
        emit(
          HomeSectionsLoaded(
            sections: sections,
            pagination: pagination,
            hasMore: hasMore,
            isLoadingMore: false,
            currentPage: pagination?.currentPage ?? 1,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMoreHomeSections(
    LoadMoreHomeSectionsEvent event,
    Emitter<HomeSectionsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! HomeSectionsLoaded) return;
    if (currentState.isLoadingMore || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));
    final nextPage = currentState.currentPage + 1;
    final effectiveLat = event.lat ?? event.latitude ?? _lastLat;
    final effectiveLng = event.lng ?? event.longitude ?? _lastLng;

    logger.i('🏷️ HomeSectionsBloc: Loading more sections for ${event.homeTabSlug}, page=$nextPage, lat=$effectiveLat, lng=$effectiveLng');

    final result = await getHomeSectionsUseCase(
      GetHomeSectionsParams(
        homeTabSlug: event.homeTabSlug,
        page: nextPage,
        limit: 10,
        includeEmpty: false,
        lat: effectiveLat,
        lng: effectiveLng,
        latitude: effectiveLat,
        longitude: effectiveLng,
      ),
    );

    result.fold(
      (failure) {
        logger.w('⚠️ HomeSectionsBloc LoadMore failed: ${failure.message}');
        emit(currentState.copyWith(isLoadingMore: false));
      },
      (response) {
        final existingList = List<HomeSectionModel>.from(currentState.sections);
        for (final newSec in response.data) {
          final alreadyExists = existingList.any(
            (sec) => (sec.id != null && sec.id == newSec.id) || (sec.slug != null && sec.slug == newSec.slug),
          );
          if (!alreadyExists) {
            existingList.add(newSec);
          }
        }
        existingList.sort((a, b) => (a.priority ?? 0).compareTo(b.priority ?? 0));

        final pagination = response.pagination;
        final hasMore = pagination != null && pagination.currentPage < pagination.totalPages;

        emit(
          currentState.copyWith(
            sections: existingList,
            pagination: pagination,
            hasMore: hasMore,
            isLoadingMore: false,
            currentPage: nextPage,
          ),
        );
      },
    );
  }

  Future<void> _onRefreshHomeSections(
    RefreshHomeSectionsEvent event,
    Emitter<HomeSectionsState> emit,
  ) async {
    final effectiveLat = event.lat ?? event.latitude ?? _lastLat;
    final effectiveLng = event.lng ?? event.longitude ?? _lastLng;

    logger.i('🏷️ HomeSectionsBloc: Refreshing sections for tab slug=${event.homeTabSlug}, lat=$effectiveLat, lng=$effectiveLng');
    final result = await getHomeSectionsUseCase(
      GetHomeSectionsParams(
        homeTabSlug: event.homeTabSlug,
        page: 1,
        limit: 10,
        includeEmpty: false,
        lat: effectiveLat,
        lng: effectiveLng,
        latitude: effectiveLat,
        longitude: effectiveLng,
      ),
    );

    result.fold(
      (failure) {
        logger.e('❌ HomeSectionsBloc Refresh ERROR: ${failure.message}');
      },
      (response) {
        final sections = List<HomeSectionModel>.from(response.data);
        sections.sort((a, b) => (a.priority ?? 0).compareTo(b.priority ?? 0));
        final pagination = response.pagination;
        final hasMore = pagination != null && pagination.currentPage < pagination.totalPages;

        emit(
          HomeSectionsLoaded(
            sections: sections,
            pagination: pagination,
            hasMore: hasMore,
            isLoadingMore: false,
            currentPage: 1,
          ),
        );
      },
    );
  }
}

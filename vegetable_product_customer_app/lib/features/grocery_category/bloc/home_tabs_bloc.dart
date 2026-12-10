import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import '../domain/usecase/get_home_tabs_usecase.dart';
import 'home_tabs_event.dart';
import 'home_tabs_state.dart';

class HomeTabsBloc extends Bloc<HomeTabsEvent, HomeTabsState> {
  final GetHomeTabsUseCase getHomeTabsUseCase;

  HomeTabsBloc(this.getHomeTabsUseCase) : super(HomeTabsInitial()) {
    on<FetchHomeTabsEvent>(_onFetchHomeTabs);
  }

  Future<void> _onFetchHomeTabs(
    FetchHomeTabsEvent event,
    Emitter<HomeTabsState> emit,
  ) async {
    emit(HomeTabsLoading());
    logger.i('🏷️ HomeTabsBloc: Fetching tabs for ${event.mainCategorySlug}');

    final result = await getHomeTabsUseCase(
      GetHomeTabsParams(
        mainCategorySlug: event.mainCategorySlug,
        page: event.page,
        limit: event.limit,
      ),
    );

    result.fold(
      (failure) {
        logger.e('❌ HomeTabsBloc ERROR: ${failure.message}');
        emit(HomeTabsError(failure.message));
      },
      (response) {
        logger.i('✅ HomeTabsBloc: Successfully fetched ${response.data.length} tabs');
        emit(HomeTabsLoaded(tabs: response.data));
      },
    );
  }
}

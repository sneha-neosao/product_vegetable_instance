import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/errors/failures.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';
import '../../usecases/homePage_usecase.dart';
import './homePage_event.dart';
import './homePage_state.dart';

class HomePageBloc extends Bloc<HomePageEvent, HomePageState> {
  final HomePageUseCase homePageUseCase;

  HomePageModel? _cachedModel;

  HomePageBloc(this.homePageUseCase) : super(HomePageInitial()) {
    on<FetchHomePageData>(_onFetchHomePageData);
  }

  void _onFetchHomePageData(
    FetchHomePageData event,
    Emitter<HomePageState> emit,
  ) async {
    if (_cachedModel == null && state is! HomePageLoaded) {
      emit(HomePageLoading());
    }

    final params = HomePageParams(
      mainCategorySlug: event.mainCategorySlug,
      homeTabSlug: event.homeTabSlug,
      lat: event.lat,
      lng: event.lng,
      q: event.q,
    );

    final result = await homePageUseCase(params);

    result.fold(
      (Failure failure) {
        logger.e("🏠 HomePageBloc ERROR: ${failure.message}");
        emit(HomePageError(failure.message));
      },
      (newData) {
        final hasQuery = event.q != null && event.q!.isNotEmpty;
        
        if (hasQuery) {
          emit(HomePageLoaded(newData));
        } else {
          if (event.homeTabSlug == null || event.homeTabSlug!.isEmpty) {
            _cachedModel = newData;
          } else {
            final List<HomeTabModel> oldTabs = List.from(_cachedModel?.data?.homeTabs ?? []);
            final newTabs = newData.data?.homeTabs ?? [];

            if (newTabs.isNotEmpty) {
              final updatedTab = newTabs.first;

              bool found = false;
              for (int i = 0; i < oldTabs.length; i++) {
                if (oldTabs[i].slug == updatedTab.slug) {
                  oldTabs[i] = updatedTab;
                  found = true;
                  break;
                }
              }
              if (!found) {
                oldTabs.add(updatedTab);
              }
            }

            _cachedModel = HomePageModel(
              status: newData.status,
              message: newData.message,
              data: HomePageData(
                mainCategory: newData.data?.mainCategory ?? _cachedModel?.data?.mainCategory,
                homeTabs: oldTabs,
              ),
            );
          }

          emit(HomePageLoaded(_cachedModel!));
        }
      },
    );
  }
}

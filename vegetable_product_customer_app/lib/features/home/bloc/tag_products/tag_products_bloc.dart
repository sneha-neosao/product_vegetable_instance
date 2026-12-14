import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/features/home/domain/usecase/get_tag_products_usecase.dart';

import 'tag_products_event.dart';
import 'tag_products_state.dart';

class HomeTagProductsBloc
    extends Bloc<HomeTagProductsEvent, HomeTagProductsState> {
  final GetTagProductsUseCase getTagProductsUseCase;

  HomeTagProductsBloc(this.getTagProductsUseCase)
    : super(const HomeTagProductsInitial()) {
    on<FetchHomeTagProductsEvent>(_onFetch);
  }

  Future<void> _onFetch(
    FetchHomeTagProductsEvent event,
    Emitter<HomeTagProductsState> emit,
  ) async {
    emit(const HomeTagProductsLoading());
    final result = await getTagProductsUseCase(
      GetTagProductsParams(lat: event.lat, lng: event.lng),
    );
    result.fold((failure) {
      logger.e('Home tag products request failed: ${failure.message}');
      emit(HomeTagProductsError(failure.message));
    }, (response) => emit(HomeTagProductsLoaded(response)));
  }
}

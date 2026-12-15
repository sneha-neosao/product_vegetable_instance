import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/features/home/domain/usecase/get_sliders_usecase.dart';

import 'sliders_event.dart';
import 'sliders_state.dart';

class SlidersBloc extends Bloc<SlidersEvent, SlidersState> {
  final GetSlidersUseCase getSlidersUseCase;

  SlidersBloc(this.getSlidersUseCase) : super(const SlidersInitial()) {
    on<FetchSlidersEvent>(_onFetch);
  }

  Future<void> _onFetch(
    FetchSlidersEvent event,
    Emitter<SlidersState> emit,
  ) async {
    emit(const SlidersLoading());
    final result = await getSlidersUseCase(
      GetSlidersParams(page: event.page, limit: event.limit),
    );

    result.fold((failure) {
      logger.e('Home sliders request failed: ${failure.message}');
      emit(SlidersError(failure.message));
    }, (response) => emit(SlidersLoaded(response)));
  }
}

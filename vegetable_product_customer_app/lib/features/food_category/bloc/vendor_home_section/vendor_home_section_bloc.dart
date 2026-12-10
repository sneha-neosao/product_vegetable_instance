import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import '../../../../core/utils/logger.dart';
import '../../data/domain/usecase/get_vendor_home_sections_usecase.dart';
import '../../data/domain/usecase/get_vendor_home_section_filters_usecase.dart';
import 'vendor_home_section_event.dart';
import 'vendor_home_section_state.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_home_section_model.dart';

class VendorHomeSectionBloc extends Bloc<VendorHomeSectionEvent, VendorHomeSectionState> {
  final GetVendorHomeSectionsUseCase getVendorHomeSectionsUseCase;
  final GetVendorHomeSectionFiltersUseCase getVendorHomeSectionFiltersUseCase;

  VendorHomeSectionBloc({
    required this.getVendorHomeSectionsUseCase,
    required this.getVendorHomeSectionFiltersUseCase,
  }) : super(VendorHomeSectionState.initial()) {
    on<FetchVendorHomeSectionsEvent>(_onFetchVendorHomeSections);
    on<FetchVendorHomeSectionFiltersEvent>(_onFetchVendorHomeSectionFilters);
  }

  void _onFetchVendorHomeSections(
    FetchVendorHomeSectionsEvent event,
    Emitter<VendorHomeSectionState> emit,
  ) async {
    emit(state.copyWith(isHomeSectionsLoading: true, homeSectionsError: null));

    final result = await getVendorHomeSectionsUseCase(
      GetVendorHomeSectionsParams(
        lat: event.lat,
        lng: event.lng,
        sortBy: event.sortBy,
        foodType: event.foodType,
      ),
    );

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            isHomeSectionsLoading: false,
            homeSectionsError: failure.message,
          ),
        );
      },
      (response) {
        final sections = List<VendorHomeSection>.from(response.data ?? []);
        sections.sort((a, b) {
          final aPriority = a.priority ?? 999999;
          final bPriority = b.priority ?? 999999;
          return aPriority.compareTo(bPriority);
        });
        emit(
          state.copyWith(
            isHomeSectionsLoading: false,
            homeSections: sections,
          ),
        );
      },
    );
  }

  void _onFetchVendorHomeSectionFilters(
    FetchVendorHomeSectionFiltersEvent event,
    Emitter<VendorHomeSectionState> emit,
  ) async {
    emit(state.copyWith(isFiltersLoading: true, filtersError: null));

    final result = await getVendorHomeSectionFiltersUseCase(NoParams());

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            isFiltersLoading: false,
            filtersError: failure.message,
          ),
        );
      },
      (response) {
        emit(
          state.copyWith(
            isFiltersLoading: false,
            filters: response.data,
          ),
        );
      },
    );
  }
}

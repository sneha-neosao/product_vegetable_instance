import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/support_usecases.dart';
import 'support_categories_event.dart';
import 'support_categories_state.dart';

class SupportCategoriesBloc extends Bloc<SupportCategoriesEvent, SupportCategoriesState> {
  final GetSupportCategoriesUseCase getSupportCategoriesUseCase;

  SupportCategoriesBloc({required this.getSupportCategoriesUseCase})
      : super(SupportCategoriesInitial()) {
    on<FetchSupportCategoriesEvent>(_onFetchCategories);
  }

  Future<void> _onFetchCategories(
    FetchSupportCategoriesEvent event,
    Emitter<SupportCategoriesState> emit,
  ) async {
    emit(SupportCategoriesLoading());
    final result = await getSupportCategoriesUseCase(event.isOrderRelated);
    result.fold(
      (failure) => emit(SupportCategoriesError(failure.message)),
      (categories) => emit(SupportCategoriesLoaded(categories)),
    );
  }
}

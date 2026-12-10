import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/logger.dart';
import '../domain/usecase/mainCategories_usecase.dart';
import './mainCategories_event.dart';
import './mainCategories_state.dart';

class MainCategoriesBloc
    extends Bloc<MainCategoriesEvent, MainCategoriesState> {
  final MainCategoriesUseCase useCase;

  MainCategoriesBloc(this.useCase) : super(MainCategoriesInitial()) {
    on<FetchMainCategories>((event, emit) async {
      if (state is! MainCategoriesLoaded) {
        emit(MainCategoriesLoading());
      }

      final res = await useCase(MainCategoriesParams(page: event.page, limit: event.limit));

      res.fold(
        (failure) {
          if (state is! MainCategoriesLoaded) {
            emit(MainCategoriesError(failure.message));
          }
        },
        (data) {
          emit(MainCategoriesLoaded(data));
        },
      );
    });
  }
}

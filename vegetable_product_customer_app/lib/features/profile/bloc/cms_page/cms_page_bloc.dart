import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/usecase/get_cms_page_usecase.dart';
import 'cms_page_event.dart';
import 'cms_page_state.dart';

class CmsPageBloc extends Bloc<CmsPageEvent, CmsPageState> {
  final GetCmsPageUseCase getCmsPageUseCase;

  CmsPageBloc({required this.getCmsPageUseCase}) : super(const CmsPageInitial()) {
    on<FetchCmsPageEvent>(_onFetchCmsPage);
  }

  void _onFetchCmsPage(
    FetchCmsPageEvent event,
    Emitter<CmsPageState> emit,
  ) async {
    emit(const CmsPageLoading());

    final result = await getCmsPageUseCase(GetCmsPageParams(pageKey: event.pageKey));

    result.fold(
      (failure) {
        emit(CmsPageError(failure.message));
      },
      (response) {
        final page = response.data;
        if (page == null) {
          emit(const CmsPageEmpty());
        } else {
          emit(CmsPageLoaded(page));
        }
      },
    );
  }
}

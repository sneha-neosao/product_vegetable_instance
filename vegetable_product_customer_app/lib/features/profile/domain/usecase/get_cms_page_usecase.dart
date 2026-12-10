import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/cms_model/cms_page_model.dart';

class GetCmsPageUseCase implements UseCase<CmsPageResponse, GetCmsPageParams> {
  final Repository _repository;

  GetCmsPageUseCase(this._repository);

  @override
  Future<Either<Failure, CmsPageResponse>> call(GetCmsPageParams params) async {
    return await _repository.fetchCmsPage(params);
  }
}

class GetCmsPageParams extends Equatable {
  final String pageKey;

  const GetCmsPageParams({required this.pageKey});

  @override
  List<Object?> get props => [pageKey];
}

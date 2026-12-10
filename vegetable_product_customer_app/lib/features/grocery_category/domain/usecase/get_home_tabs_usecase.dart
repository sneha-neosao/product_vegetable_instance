import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/category_model/homeTab_model.dart';
import '../../../../remote/repositories/repository_impl.dart';

class GetHomeTabsParams extends Equatable {
  final String mainCategorySlug;
  final int page;
  final int limit;

  const GetHomeTabsParams({
    required this.mainCategorySlug,
    this.page = 1,
    this.limit = 10,
  });

  @override
  List<Object?> get props => [mainCategorySlug, page, limit];
}

class GetHomeTabsUseCase implements UseCase<HomeTabsResponse, GetHomeTabsParams> {
  final Repository repository;

  GetHomeTabsUseCase(this.repository);

  @override
  Future<Either<Failure, HomeTabsResponse>> call(GetHomeTabsParams params) {
    return repository.fetchHomeTabs(
      mainCategorySlug: params.mainCategorySlug,
      page: params.page,
      limit: params.limit,
    );
  }
}

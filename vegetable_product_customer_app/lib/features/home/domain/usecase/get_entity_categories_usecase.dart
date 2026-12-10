import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/category_model/entity_category_model.dart';

class GetEntityCategoriesParams extends Equatable {
  final int page;
  final int limit;

  const GetEntityCategoriesParams({this.page = 1, this.limit = 10});

  @override
  List<Object?> get props => [page, limit];
}

class GetEntityCategoriesUseCase implements UseCase<EntityCategoryResponse, GetEntityCategoriesParams> {
  final Repository _repository;

  GetEntityCategoriesUseCase(this._repository);

  @override
  Future<Either<Failure, EntityCategoryResponse>> call(GetEntityCategoriesParams params) async {
    return await _repository.fetchEntityCategories(params);
  }
}

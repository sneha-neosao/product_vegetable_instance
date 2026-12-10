import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/category_model/mainCategory_model.dart';

class MainCategoriesUseCase implements UseCase<MainCategoryModel, MainCategoriesParams> {
  final Repository _repository;

  MainCategoriesUseCase(this._repository);

  @override
  Future<Either<Failure, MainCategoryModel>> call(MainCategoriesParams params) async {
    return await _repository.getMainCategories(params);
  }
}

class MainCategoriesParams extends Equatable {
  final int page;
  final int limit;

  const MainCategoriesParams({this.page = 1, this.limit = 10});

  @override
  List<Object?> get props => [page, limit];
}

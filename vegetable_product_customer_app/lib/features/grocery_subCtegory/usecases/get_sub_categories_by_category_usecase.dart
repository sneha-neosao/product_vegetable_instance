import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/category_model/homePage_model.dart';
import '../../../../remote/repositories/repository_impl.dart';

class GetSubCategoriesByCategoryUseCase implements UseCase<List<SubCategoryModel>, String> {
  final Repository repository;

  GetSubCategoriesByCategoryUseCase(this.repository);

  @override
  Future<Either<Failure, List<SubCategoryModel>>> call(String categorySlug) {
    return repository.fetchSubCategoriesByCategory(categorySlug);
  }
}

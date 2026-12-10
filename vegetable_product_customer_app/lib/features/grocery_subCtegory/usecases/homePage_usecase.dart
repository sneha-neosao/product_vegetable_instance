import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vegetable_product_app/remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/core/errors/failures.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';

class HomePageParams extends Equatable {
  final String mainCategorySlug;
  final String? homeTabSlug;
  final double lat;
  final double lng;
  final String? q;

  const HomePageParams({
    required this.mainCategorySlug,
    this.homeTabSlug,
    required this.lat,
    required this.lng,
    this.q,
  });

  @override
  List<Object?> get props => [mainCategorySlug, homeTabSlug, lat, lng, q];
}

class HomePageUseCase implements UseCase<HomePageModel, HomePageParams> {
  final Repository _repository;

  HomePageUseCase(this._repository);

  @override
  Future<Either<Failure, HomePageModel>> call(HomePageParams params) async {
    return await _repository.fetchHomePageData(params);
  }
}

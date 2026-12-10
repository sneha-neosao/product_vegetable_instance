import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/category_model/home_sections_response.dart';
import '../../../../remote/repositories/repository_impl.dart';

class GetHomeSectionsParams extends Equatable {
  final String homeTabSlug;
  final int page;
  final int limit;
  final bool includeEmpty;
  final double? lat;
  final double? lng;
  final double? latitude;
  final double? longitude;

  const GetHomeSectionsParams({
    required this.homeTabSlug,
    this.page = 1,
    this.limit = 10,
    this.includeEmpty = false,
    this.lat,
    this.lng,
    this.latitude,
    this.longitude,
  });

  @override
  List<Object?> get props => [
        homeTabSlug,
        page,
        limit,
        includeEmpty,
        lat,
        lng,
        latitude,
        longitude,
      ];
}

class GetHomeSectionsUseCase implements UseCase<HomeSectionsResponse, GetHomeSectionsParams> {
  final Repository repository;

  GetHomeSectionsUseCase(this.repository);

  @override
  Future<Either<Failure, HomeSectionsResponse>> call(GetHomeSectionsParams params) {
    return repository.fetchHomeSections(
      homeTabSlug: params.homeTabSlug,
      page: params.page,
      limit: params.limit,
      includeEmpty: params.includeEmpty,
      lat: params.lat,
      lng: params.lng,
      latitude: params.latitude,
      longitude: params.longitude,
    );
  }
}

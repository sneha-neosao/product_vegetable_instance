import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/address_model/places_model.dart';

class SearchPlacesUseCase
    implements UseCase<List<PlacesSuggestion>, SearchPlacesParams> {
  final Repository _repository;

  SearchPlacesUseCase(this._repository);

  @override
  Future<Either<Failure, List<PlacesSuggestion>>> call(
      SearchPlacesParams params) async {
    return await _repository.searchPlaces(params);
  }
}

class SearchPlacesParams extends Equatable {
  final String query;

  const SearchPlacesParams({required this.query});

  @override
  List<Object?> get props => [query];
}

class GetPlaceDetailsUseCase
    implements UseCase<PlaceDetails, GetPlaceDetailsParams> {
  final Repository _repository;

  GetPlaceDetailsUseCase(this._repository);

  @override
  Future<Either<Failure, PlaceDetails>> call(
      GetPlaceDetailsParams params) async {
    return await _repository.getPlaceDetails(params);
  }
}

class GetPlaceDetailsParams extends Equatable {
  final String placeId;

  const GetPlaceDetailsParams({required this.placeId});

  @override
  List<Object?> get props => [placeId];
}

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vegetable_product_app/core/errors/failures.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/remote/models/category_model/slider_model.dart';
import 'package:vegetable_product_app/remote/repositories/repository_impl.dart';

class GetSlidersUseCase
    implements UseCase<SliderListResponse, GetSlidersParams> {
  final Repository _repository;

  GetSlidersUseCase(this._repository);

  @override
  Future<Either<Failure, SliderListResponse>> call(GetSlidersParams params) {
    return _repository.fetchSliders(params);
  }
}

class GetSlidersParams extends Equatable {
  final int page;
  final int limit;

  const GetSlidersParams({this.page = 1, this.limit = 10});

  @override
  List<Object?> get props => [page, limit];
}

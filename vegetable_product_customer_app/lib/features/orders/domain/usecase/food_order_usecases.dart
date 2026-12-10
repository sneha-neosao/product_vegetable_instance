import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/order_model/food_order_model.dart';

class GetFoodOrdersListUseCase implements UseCase<FoodOrderListResponse, NoParams> {
  final Repository _repository;

  GetFoodOrdersListUseCase(this._repository);

  @override
  Future<Either<Failure, FoodOrderListResponse>> call(NoParams params) async {
    return await _repository.getFoodOrdersList(params);
  }
}

class GetFoodOrderDetailsUseCase implements UseCase<FoodOrderDetailsModel, GetFoodOrderDetailsParams> {
  final Repository _repository;

  GetFoodOrderDetailsUseCase(this._repository);

  @override
  Future<Either<Failure, FoodOrderDetailsModel>> call(GetFoodOrderDetailsParams params) async {
    return await _repository.getFoodOrderDetails(params);
  }
}

class GetFoodOrderDetailsParams extends Equatable {
  final String uuId;

  const GetFoodOrderDetailsParams({required this.uuId});

  @override
  List<Object?> get props => [uuId];
}

class PlaceFoodOrderUseCase implements UseCase<FoodOrderDetailsModel, PlaceFoodOrderParams> {
  final Repository _repository;

  PlaceFoodOrderUseCase(this._repository);

  @override
  Future<Either<Failure, FoodOrderDetailsModel>> call(PlaceFoodOrderParams params) async {
    return await _repository.placeFoodOrder(params);
  }
}

class PlaceFoodOrderParams extends Equatable {
  final int vendorId;
  final String customerUuid;
  final String addressUuid;
  final String? couponCode;
  final int? applyWalletPoints;
  final String paymentMode;
  final String? customerNote;
  final List<Map<String, dynamic>> items;
  final double? lat;
  final double? lng;

  const PlaceFoodOrderParams({
    required this.vendorId,
    required this.customerUuid,
    required this.addressUuid,
    this.couponCode,
    this.applyWalletPoints,
    required this.paymentMode,
    this.customerNote,
    required this.items,
    this.lat,
    this.lng,
  });

  @override
  List<Object?> get props => [
        vendorId,
        customerUuid,
        addressUuid,
        couponCode,
        applyWalletPoints,
        paymentMode,
        customerNote,
        items,
        lat,
        lng,
      ];
}

class CancelFoodOrderUseCase implements UseCase<FoodCancelOrderResponseModel, CancelFoodOrderParams> {
  final Repository _repository;

  CancelFoodOrderUseCase(this._repository);

  @override
  Future<Either<Failure, FoodCancelOrderResponseModel>> call(CancelFoodOrderParams params) async {
    return await _repository.cancelFoodOrder(params);
  }
}

class CancelFoodOrderParams extends Equatable {
  final String uuId;
  final String note;

  const CancelFoodOrderParams({required this.uuId, required this.note});

  @override
  List<Object?> get props => [uuId, note];
}

class GetAvailableFoodCouponsUseCase implements UseCase<List<dynamic>, GetAvailableFoodCouponsParams> {
  final Repository _repository;

  GetAvailableFoodCouponsUseCase(this._repository);

  @override
  Future<Either<Failure, List<dynamic>>> call(GetAvailableFoodCouponsParams params) async {
    return await _repository.getAvailableFoodCoupons(params);
  }
}

class GetAvailableFoodCouponsParams extends Equatable {
  final String vendorUuid;

  const GetAvailableFoodCouponsParams({required this.vendorUuid});

  @override
  List<Object?> get props => [vendorUuid];
}

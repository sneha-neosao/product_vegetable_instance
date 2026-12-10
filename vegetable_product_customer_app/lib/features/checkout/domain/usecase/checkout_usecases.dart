import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/checkout_model/checkout_model.dart';

class GetAvailableSlotsUseCase
    implements UseCase<List<SlotModel>, NoParams> {
  final Repository _repository;

  GetAvailableSlotsUseCase(this._repository);

  @override
  Future<Either<Failure, List<SlotModel>>> call(NoParams params) async {
    return await _repository.getAvailableSlots(params);
  }
}

class GetOrderSettingsUseCase
    implements UseCase<OrderSettingsModel, NoParams> {
  final Repository _repository;

  GetOrderSettingsUseCase(this._repository);

  @override
  Future<Either<Failure, OrderSettingsModel>> call(NoParams params) async {
    return await _repository.getOrderSettings(params);
  }
}

class PlaceOrderUseCase
    implements UseCase<PlaceOrderResponseModel, PlaceOrderParams> {
  final Repository _repository;

  PlaceOrderUseCase(this._repository);

  @override
  Future<Either<Failure, PlaceOrderResponseModel>> call(
      PlaceOrderParams params) async {
    return await _repository.placeOrder(params);
  }
}

class PlaceOrderParams extends Equatable {
  final String paymentMode;
  final String addressUuid;
  final String? slotUuid;
  final String? customerNote;
  final String? couponCode;

  const PlaceOrderParams({
    required this.paymentMode,
    required this.addressUuid,
    this.slotUuid,
    this.customerNote,
    this.couponCode,
  });

  @override
  List<Object?> get props =>
      [paymentMode, addressUuid, slotUuid, customerNote, couponCode];
}

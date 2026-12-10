import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/checkout_model/checkout_model.dart';
import '../../../../remote/repositories/repository_impl.dart';
import '../domain/usecase/checkout_usecases.dart';
import './checkout_event.dart';
import './checkout_state.dart';

class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  final Repository repository;

  CheckoutBloc({required this.repository}) : super(CheckoutInitial()) {
    on<LoadCheckoutDataEvent>(_onLoadCheckoutData);
    on<PlaceOrderEvent>(_onPlaceOrder);
  }

  Future<void> _onLoadCheckoutData(
    LoadCheckoutDataEvent event,
    Emitter<CheckoutState> emit,
  ) async {
    emit(CheckoutLoading());
    
    final slotsResult = await repository.getAvailableSlots(NoParams());
    final settingsResult = await repository.getOrderSettings(NoParams());

    final List<SlotModel> slots = slotsResult.fold(
      (failure) => <SlotModel>[],
      (slotsList) => slotsList,
    );

    settingsResult.fold(
      (failure) {
        slotsResult.fold(
          (_) => emit(CheckoutError(failure.message)),
          (s) {
            // Even if settings failed, if slots succeeded we could construct fallback, or emit error
            emit(CheckoutError(failure.message));
          },
        );
      },
      (settings) {
        emit(CheckoutLoaded(slots: slots, settings: settings));
      },
    );
  }

  Future<void> _onPlaceOrder(
    PlaceOrderEvent event,
    Emitter<CheckoutState> emit,
  ) async {
    final currentState = state;
    
    emit(OrderPlacing());
    final result = await repository.placeOrder(
      PlaceOrderParams(
        paymentMode: event.paymentMode,
        addressUuid: event.addressUuid,
        slotUuid: event.slotUuid,
        customerNote: event.customerNote,
        couponCode: event.couponCode,
      ),
    );

    result.fold(
      (failure) {
        emit(OrderPlacedFailure(failure.message));
        if (currentState is CheckoutLoaded) {
          emit(currentState);
        }
      },
      (response) => emit(OrderPlacedSuccess(response)),
    );
  }
}

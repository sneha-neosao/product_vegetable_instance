import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/repositories/repository_impl.dart';
import '../domain/usecase/grocery_order_usecases.dart';
import './order_event.dart';
import './order_state.dart';

class GroceryOrderBloc extends Bloc<OrderEvent, OrderState> {
  final Repository repository;

  GroceryOrderBloc({required this.repository}) : super(OrderInitial()) {
    on<FetchOrdersListEvent>(_onFetchOrdersList);
    on<FetchOrderDetailsEvent>(_onFetchOrderDetails);
    on<CancelOrderEvent>(_onCancelOrder);
  }

  Future<void> _onFetchOrdersList(
    FetchOrdersListEvent event,
    Emitter<OrderState> emit,
  ) async {
    emit(OrderListLoading());
    final result = await repository.getOrdersList(NoParams());
    result.fold(
      (failure) => emit(OrderListError(failure.message)),
      (response) => emit(OrderListLoaded(response.orders)),
    );
  }

  Future<void> _onFetchOrderDetails(
    FetchOrderDetailsEvent event,
    Emitter<OrderState> emit,
  ) async {
    emit(OrderDetailsLoading());
    final result = await repository.getOrderDetails(GetOrderDetailsParams(uuId: event.uuId));
    result.fold(
      (failure) => emit(OrderDetailsError(failure.message)),
      (details) => emit(OrderDetailsLoaded(details)),
    );
  }

  Future<void> _onCancelOrder(
    CancelOrderEvent event,
    Emitter<OrderState> emit,
  ) async {
    emit(OrderCancelling());
    final result = await repository.cancelOrder(CancelOrderParams(uuId: event.uuId, note: event.note));
    result.fold(
      (failure) => emit(OrderCancelError(failure.message)),
      (response) => emit(OrderCancelled("Order cancelled successfully")),
    );
  }
}

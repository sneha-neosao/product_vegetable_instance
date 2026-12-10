import 'package:vegetable_product_app/features/wallet/domain/usecase/wallet_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../remote/repositories/repository_impl.dart';
import './wallet_event.dart';
import './wallet_state.dart';

class WalletBloc extends Bloc<WalletEvent, WalletState> {
  WalletBloc({required Repository repository})
      : super(const WalletDataState()) {
    on<FetchWalletSummary>((event, emit) async {
      final current = state is WalletDataState
          ? state as WalletDataState
          : const WalletDataState();
      emit(current.copyWith(
        isSummaryLoading: true,
        clearSummaryError: true,
      ));
      try {
        final summary = await repository.getWalletSummary();
        final updated = state is WalletDataState ? state as WalletDataState : current;
        emit(updated.copyWith(
          summary: summary,
          isSummaryLoading: false,
        ));
      } catch (e) {
        final updated = state is WalletDataState ? state as WalletDataState : current;
        emit(updated.copyWith(
          isSummaryLoading: false,
          summaryError: e.toString(),
        ));
      }
    });

    on<FetchWalletTransactions>((event, emit) async {
      final current = state is WalletDataState
          ? state as WalletDataState
          : const WalletDataState();
      emit(current.copyWith(
        isTransactionsLoading: true,
        clearTransactionsError: true,
      ));
      try {
        final response = await repository.getWalletTransactions(
            GetWalletTransactionsParams(page: event.page, limit: event.limit)
        );
        final updated = state is WalletDataState ? state as WalletDataState : current;
        emit(updated.copyWith(
          transactionsResponse: response,
          isTransactionsLoading: false,
        ));
      } catch (e) {
        final updated = state is WalletDataState ? state as WalletDataState : current;
        emit(updated.copyWith(
          isTransactionsLoading: false,
          transactionsError: e.toString(),
        ));
      }
    });

    on<ApplyWalletPoints>((event, emit) async {
      final current = state is WalletDataState
          ? state as WalletDataState
          : const WalletDataState();
      emit(current.copyWith(isActionLoading: true, clearApplyError: true));
      try {
        final response = await repository.applyWallet(ApplyWalletParams(points: event.points));
        final int pts = response.points > 0 ? response.points : event.points;
        final double rate = (current.summary != null &&
                current.summary!.walletBalancePoints > 0 &&
                current.summary!.walletBalanceRupees > 0)
            ? (current.summary!.walletBalanceRupees / current.summary!.walletBalancePoints)
            : 0.20;
        final double rs = response.rupees > 0 ? response.rupees : (pts * rate);
        final appliedState = current.copyWith(
          isActionLoading: false,
          applyStatus: WalletApplyStatus.applied,
          appliedPoints: pts,
          appliedRupees: rs,
        );
        emit(appliedState);
        emit(WalletActionSuccess(
          response.message,
          data: response,
          summary: appliedState.summary,
          transactionsResponse: appliedState.transactionsResponse,
          applyStatus: WalletApplyStatus.applied,
          appliedPoints: pts,
          appliedRupees: rs,
        ));
        add(FetchWalletSummary());
      } catch (e) {
        final failedState = current.copyWith(
          isActionLoading: false,
          applyStatus: WalletApplyStatus.failed,
          applyError: e.toString(),
        );
        emit(failedState);
        emit(WalletActionError(
          e.toString(),
          summary: failedState.summary,
          transactionsResponse: failedState.transactionsResponse,
          applyStatus: WalletApplyStatus.failed,
          applyError: e.toString(),
        ));
      }
    });

    on<RemoveWalletPoints>((event, emit) async {
      final current = state is WalletDataState
          ? state as WalletDataState
          : const WalletDataState();
      emit(current.copyWith(isActionLoading: true, clearApplyError: true));
      try {
        final response = await repository.removeWallet();
        final removedState = current.copyWith(
          isActionLoading: false,
          applyStatus: WalletApplyStatus.none,
          appliedPoints: 0,
          appliedRupees: 0.0,
        );
        emit(removedState);
        emit(WalletActionSuccess(
          response.message,
          data: response,
          summary: removedState.summary,
          transactionsResponse: removedState.transactionsResponse,
          applyStatus: WalletApplyStatus.none,
          appliedPoints: 0,
          appliedRupees: 0.0,
        ));
        add(FetchWalletSummary());
      } catch (e) {
        final failedState = current.copyWith(
          isActionLoading: false,
          applyError: e.toString(),
        );
        emit(failedState);
        emit(WalletActionError(
          e.toString(),
          summary: failedState.summary,
          transactionsResponse: failedState.transactionsResponse,
          applyStatus: current.applyStatus,
          applyError: e.toString(),
        ));
      }
    });
  }
}

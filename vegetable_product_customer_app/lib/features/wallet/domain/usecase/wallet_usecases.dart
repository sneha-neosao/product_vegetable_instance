import 'package:equatable/equatable.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/wallet_model/wallet_model.dart';

class GetWalletSummaryUseCase {
  final Repository _repository;

  GetWalletSummaryUseCase(this._repository);

  Future<WalletSummary> call() async {
    return await _repository.getWalletSummary();
  }
}

class GetWalletTransactionsUseCase {
  final Repository _repository;

  GetWalletTransactionsUseCase(this._repository);

  Future<WalletTransactionsResponse> call(GetWalletTransactionsParams params) async {
    return await _repository.getWalletTransactions(params);
  }
}

class GetWalletTransactionsParams extends Equatable {
  final int page;
  final int limit;

  const GetWalletTransactionsParams({required this.page, required this.limit});

  @override
  List<Object?> get props => [page, limit];
}

class ApplyWalletUseCase {
  final Repository _repository;

  ApplyWalletUseCase(this._repository);

  Future<WalletApplyResponse> call(ApplyWalletParams params) async {
    return await _repository.applyWallet(params);
  }
}

class ApplyWalletParams extends Equatable {
  final int points;

  const ApplyWalletParams({required this.points});

  @override
  List<Object?> get props => [points];
}

class RemoveWalletUseCase {
  final Repository _repository;

  RemoveWalletUseCase(this._repository);

  Future<WalletRemoveResponse> call() async {
    return await _repository.removeWallet();
  }
}

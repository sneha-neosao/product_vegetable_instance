import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../remote/repositories/repository_impl.dart';
import 'package:vegetable_product_app/remote/models/wishlist_model/wishlist_model.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import '../domain/usecase/wishlist_usecases.dart';
import './wishlist_event.dart';
import './wishlist_state.dart';

class WishlistBloc extends Bloc<WishlistEvent, WishlistState> {
  final Repository repository;
  
  Set<int> wishlistedProductIds = {};
  List<WishlistItemModel> currentItems = [];

  WishlistBloc({required this.repository}) : super(WishlistInitial()) {
    on<FetchWishlist>(_onFetchWishlist);
    on<ToggleWishlistEvent>(_onToggleWishlist);
    on<ClearWishlistEvent>((event, emit) {
      wishlistedProductIds.clear();
      currentItems.clear();
      emit(WishlistInitial());
    });
  }

  Future<void> _onFetchWishlist(FetchWishlist event, Emitter<WishlistState> emit) async {
    emit(WishlistLoading());
    final result = await repository.getWishlist(const NoParams());
    
    result.fold(
      (failure) => emit(WishlistError(failure.message)),
      (items) {
        currentItems = List.from(items);
        wishlistedProductIds = items.map((e) => e.productId).toSet();
        emit(WishlistLoaded(
          items: currentItems, 
          wishlistedProductIds: Set.from(wishlistedProductIds)
        ));
      },
    );
  }

  Future<void> _onToggleWishlist(ToggleWishlistEvent event, Emitter<WishlistState> emit) async {
    final wasSaved = wishlistedProductIds.contains(event.productId);
    
    if (wasSaved) {
      wishlistedProductIds.remove(event.productId);
      currentItems.removeWhere((item) => item.productId == event.productId);
    } else {
      wishlistedProductIds.add(event.productId);
    }

    emit(WishlistLoaded(
      items: List.from(currentItems), 
      wishlistedProductIds: Set.from(wishlistedProductIds)
    ));

    final result = await repository.toggleWishlist(ToggleWishlistParams(productId: event.productId));
    
    result.fold(
      (failure) {
        if (wasSaved) {
          wishlistedProductIds.add(event.productId);
        } else {
          wishlistedProductIds.remove(event.productId);
        }
        emit(WishlistActionError(failure.message));
        emit(WishlistLoaded(
          items: List.from(currentItems), 
          wishlistedProductIds: Set.from(wishlistedProductIds)
        ));
      },
      (response) {
        if (response.isSaved) {
          wishlistedProductIds.add(event.productId);
        } else {
          wishlistedProductIds.remove(event.productId);
          currentItems.removeWhere((item) => item.productId == event.productId);
        }

        emit(WishlistActionSuccess(
          message: response.message, 
          isSaved: response.isSaved, 
          productId: event.productId
        ));
        
        emit(WishlistLoaded(
          items: List.from(currentItems), 
          wishlistedProductIds: Set.from(wishlistedProductIds)
        ));

        if (response.isSaved) {
          add(FetchWishlist());
        }
      },
    );
  }
}

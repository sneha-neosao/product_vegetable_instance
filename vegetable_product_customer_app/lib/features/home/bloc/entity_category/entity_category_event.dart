import 'package:equatable/equatable.dart';

abstract class EntityCategoryEvent extends Equatable {
  const EntityCategoryEvent();

  @override
  List<Object?> get props => [];
}

class FetchEntityCategoriesEvent extends EntityCategoryEvent {
  final int page;
  final int limit;

  const FetchEntityCategoriesEvent({this.page = 1, this.limit = 10});

  @override
  List<Object?> get props => [page, limit];
}

class LoadMoreEntityCategoriesEvent extends EntityCategoryEvent {
  const LoadMoreEntityCategoriesEvent();
}

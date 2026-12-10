import 'package:equatable/equatable.dart';
import 'package:vegetable_product_app/remote/models/category_model/entity_category_model.dart';

abstract class EntityCategoryState extends Equatable {
  const EntityCategoryState();

  @override
  List<Object?> get props => [];
}

class EntityCategoryInitial extends EntityCategoryState {
  const EntityCategoryInitial();
}

class EntityCategoryLoading extends EntityCategoryState {
  const EntityCategoryLoading();
}

class EntityCategoryLoaded extends EntityCategoryState {
  final List<EntityCategoryModel> categories;
  final bool hasMore;
  final bool isLoadingMore;
  final int currentPage;
  final int totalPages;

  const EntityCategoryLoaded(
    this.categories, {
    this.hasMore = false,
    this.isLoadingMore = false,
    this.currentPage = 1,
    this.totalPages = 1,
  });

  EntityCategoryLoaded copyWith({
    List<EntityCategoryModel>? categories,
    bool? hasMore,
    bool? isLoadingMore,
    int? currentPage,
    int? totalPages,
  }) {
    return EntityCategoryLoaded(
      categories ?? this.categories,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
    );
  }

  @override
  List<Object?> get props => [categories, hasMore, isLoadingMore, currentPage, totalPages];
}

class EntityCategoryEmpty extends EntityCategoryState {
  const EntityCategoryEmpty();
}

class EntityCategoryError extends EntityCategoryState {
  final String message;

  const EntityCategoryError(this.message);

  @override
  List<Object?> get props => [message];
}

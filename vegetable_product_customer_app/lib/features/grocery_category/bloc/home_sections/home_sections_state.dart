import 'package:equatable/equatable.dart';
import '../../../../remote/models/category_model/homePage_model.dart';
import '../../../../remote/models/category_model/mainCategory_model.dart';

abstract class HomeSectionsState extends Equatable {
  const HomeSectionsState();

  @override
  List<Object?> get props => [];
}

class HomeSectionsInitial extends HomeSectionsState {}

class HomeSectionsLoading extends HomeSectionsState {}

class HomeSectionsLoaded extends HomeSectionsState {
  final List<HomeSectionModel> sections;
  final Pagination? pagination;
  final bool hasMore;
  final bool isLoadingMore;
  final int currentPage;

  const HomeSectionsLoaded({
    required this.sections,
    this.pagination,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.currentPage = 1,
  });

  HomeSectionsLoaded copyWith({
    List<HomeSectionModel>? sections,
    Pagination? pagination,
    bool? hasMore,
    bool? isLoadingMore,
    int? currentPage,
  }) {
    return HomeSectionsLoaded(
      sections: sections ?? this.sections,
      pagination: pagination ?? this.pagination,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
    );
  }

  @override
  List<Object?> get props => [
        sections,
        pagination,
        hasMore,
        isLoadingMore,
        currentPage,
      ];
}

class HomeSectionsError extends HomeSectionsState {
  final String message;

  const HomeSectionsError(this.message);

  @override
  List<Object?> get props => [message];
}

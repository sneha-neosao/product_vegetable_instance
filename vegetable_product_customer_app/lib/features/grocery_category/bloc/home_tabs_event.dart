import 'package:equatable/equatable.dart';

abstract class HomeTabsEvent extends Equatable {
  const HomeTabsEvent();

  @override
  List<Object?> get props => [];
}

class FetchHomeTabsEvent extends HomeTabsEvent {
  final String mainCategorySlug;
  final int page;
  final int limit;

  const FetchHomeTabsEvent({
    required this.mainCategorySlug,
    this.page = 1,
    this.limit = 10,
  });

  @override
  List<Object?> get props => [mainCategorySlug, page, limit];
}

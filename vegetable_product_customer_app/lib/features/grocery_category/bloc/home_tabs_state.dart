import 'package:equatable/equatable.dart';
import '../../../../remote/models/category_model/homePage_model.dart';

abstract class HomeTabsState extends Equatable {
  const HomeTabsState();

  @override
  List<Object?> get props => [];
}

class HomeTabsInitial extends HomeTabsState {}

class HomeTabsLoading extends HomeTabsState {}

class HomeTabsLoaded extends HomeTabsState {
  final List<HomeTabModel> tabs;

  const HomeTabsLoaded({required this.tabs});

  @override
  List<Object?> get props => [tabs];
}

class HomeTabsError extends HomeTabsState {
  final String message;

  const HomeTabsError(this.message);

  @override
  List<Object?> get props => [message];
}

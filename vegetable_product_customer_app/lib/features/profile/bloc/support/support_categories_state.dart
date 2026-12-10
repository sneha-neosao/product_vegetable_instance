import 'package:equatable/equatable.dart';
import '../../../../remote/models/support_model/support_category_model.dart';

abstract class SupportCategoriesState extends Equatable {
  const SupportCategoriesState();

  @override
  List<Object?> get props => [];
}

class SupportCategoriesInitial extends SupportCategoriesState {}

class SupportCategoriesLoading extends SupportCategoriesState {}

class SupportCategoriesLoaded extends SupportCategoriesState {
  final List<SupportCategoryModel> categories;

  const SupportCategoriesLoaded(this.categories);

  @override
  List<Object?> get props => [categories];
}

class SupportCategoriesError extends SupportCategoriesState {
  final String message;

  const SupportCategoriesError(this.message);

  @override
  List<Object?> get props => [message];
}

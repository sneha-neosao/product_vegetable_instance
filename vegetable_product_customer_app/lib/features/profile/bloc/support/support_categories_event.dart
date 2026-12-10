import 'package:equatable/equatable.dart';

abstract class SupportCategoriesEvent extends Equatable {
  const SupportCategoriesEvent();

  @override
  List<Object?> get props => [];
}

class FetchSupportCategoriesEvent extends SupportCategoriesEvent {
  final bool isOrderRelated;

  const FetchSupportCategoriesEvent({this.isOrderRelated = true});

  @override
  List<Object?> get props => [isOrderRelated];
}

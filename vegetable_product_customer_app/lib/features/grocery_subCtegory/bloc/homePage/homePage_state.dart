import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';

abstract class HomePageState {}

class HomePageInitial extends HomePageState {}

class HomePageLoading extends HomePageState {}

class HomePageLoaded extends HomePageState {
  final HomePageModel homePageModel;
  HomePageLoaded(this.homePageModel);
}

class HomePageError extends HomePageState {
  final String message;
  HomePageError(this.message);
}

import 'package:vegetable_product_app/remote/models/profile_model/profile_model.dart';

abstract class ProfileState {}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileLoaded extends ProfileState {
  final ProfileResponseModel profileResponse;
  ProfileLoaded(this.profileResponse);
}

class ProfileFetchSuccess extends ProfileLoaded {
  ProfileFetchSuccess(super.profileResponse);
}

class ProfileUpdateSuccess extends ProfileState {
  final ProfileModel profile;
  final String message;
  ProfileUpdateSuccess(this.profile, this.message);
}

class ProfileDeleteSuccess extends ProfileState {
  final String message;
  ProfileDeleteSuccess(this.message);
}

class ProfileError extends ProfileState {
  final String message;
  ProfileError(this.message);
}

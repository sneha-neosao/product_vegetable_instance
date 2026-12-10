import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';

abstract class AddressState {}

class AddressInitial extends AddressState {}

class AddressLoading extends AddressState {}

class AddressLoaded extends AddressState {
  final List<AddressModel> addresses;
  AddressLoaded(this.addresses);
}

class AddressError extends AddressState {
  final String message;
  AddressError(this.message);
}

class AddressActionSuccess extends AddressState {
  final String message;
  final AddressModel? createdAddress;
  AddressActionSuccess(this.message, {this.createdAddress});
}

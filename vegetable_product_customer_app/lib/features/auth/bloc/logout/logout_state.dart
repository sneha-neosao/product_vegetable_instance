import 'package:equatable/equatable.dart';
import '../../../../remote/models/auth_model/logout_model.dart';

abstract class LogoutState extends Equatable {
  const LogoutState();

  @override
  List<Object?> get props => [];
}

class LogoutInitial extends LogoutState {}

class LogoutLoading extends LogoutState {}

class LogoutSuccess extends LogoutState {
  final LogoutModel response;

  const LogoutSuccess(this.response);

  @override
  List<Object?> get props => [response];
}

class LogoutFailure extends LogoutState {
  final String error;

  const LogoutFailure(this.error);

  @override
  List<Object?> get props => [error];
}

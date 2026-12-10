import 'package:equatable/equatable.dart';
import '../../../../remote/models/auth_model/auth_verify_model.dart';

abstract class AuthVerifyState extends Equatable {
  const AuthVerifyState();

  @override
  List<Object?> get props => [];
}

class AuthVerifyInitial extends AuthVerifyState {}

class AuthVerifyLoading extends AuthVerifyState {}

class AuthVerifySuccess extends AuthVerifyState {
  final AuthVerifyModel data;

  const AuthVerifySuccess(this.data);

  @override
  List<Object?> get props => [data];
}

class AuthVerifyFailure extends AuthVerifyState {
  final String error;

  const AuthVerifyFailure(this.error);

  @override
  List<Object?> get props => [error];
}

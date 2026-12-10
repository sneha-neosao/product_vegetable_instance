import 'package:equatable/equatable.dart';
import '../../../../remote/models/auth_model/auth_initiate_model.dart';

abstract class AuthInitiateState extends Equatable {
  const AuthInitiateState();

  @override
  List<Object?> get props => [];
}

class AuthInitiateInitial extends AuthInitiateState {}

class AuthInitiateLoading extends AuthInitiateState {}

class AuthInitiateSuccess extends AuthInitiateState {
  final AuthInitiateModel data;

  const AuthInitiateSuccess(this.data);

  @override
  List<Object?> get props => [data];
}

class AuthInitiateFailure extends AuthInitiateState {
  final String error;

  const AuthInitiateFailure(this.error);

  @override
  List<Object?> get props => [error];
}


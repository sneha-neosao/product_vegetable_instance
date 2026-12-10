import 'package:equatable/equatable.dart';

abstract class AuthInitiateEvent extends Equatable {
  const AuthInitiateEvent();

  @override
  List<Object?> get props => [];
}

class AuthInitiateRequested extends AuthInitiateEvent {
  final String phoneNumber;

  const AuthInitiateRequested({required this.phoneNumber});

  @override
  List<Object?> get props => [phoneNumber];
}


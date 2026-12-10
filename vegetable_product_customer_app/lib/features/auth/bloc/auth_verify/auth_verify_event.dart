import 'package:equatable/equatable.dart';

abstract class AuthVerifyEvent extends Equatable {
  const AuthVerifyEvent();

  @override
  List<Object?> get props => [];
}

class AuthVerifyRequested extends AuthVerifyEvent {
  final String? idToken;
  final String? phoneNumber;
  final String? otp;

  const AuthVerifyRequested({
    this.idToken,
    this.phoneNumber,
    this.otp,
  });

  @override
  List<Object?> get props => [idToken, phoneNumber, otp];
}

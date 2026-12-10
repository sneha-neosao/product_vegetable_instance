import 'dart:io';

abstract class ProfileEvent {}

class GetProfileEvent extends ProfileEvent {}

class FetchProfileEvent extends GetProfileEvent {}

class UpdateProfileEvent extends ProfileEvent {
  final String name;
  final String email;
  final String contact;
  final String? alternateNumber;
  final File? profileImage;

  UpdateProfileEvent({
    required this.name,
    required this.email,
    required this.contact,
    this.alternateNumber,
    this.profileImage,
  });
}

class DeleteAccountEvent extends ProfileEvent {}

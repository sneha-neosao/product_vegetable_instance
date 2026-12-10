import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/core/utils/profile_image_notifier.dart';
import '../../domain/usecase/profile_usecases.dart';
import './profile_event.dart';
import './profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final GetProfileUseCase getProfileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;
  final DeleteAccountUseCase deleteAccountUseCase;

  ProfileBloc({
    required this.getProfileUseCase,
    required this.updateProfileUseCase,
    required this.deleteAccountUseCase,
  }) : super(ProfileInitial()) {
    on<GetProfileEvent>(_onGetProfile);
    on<UpdateProfileEvent>(_onUpdateProfile);
    on<DeleteAccountEvent>(_onDeleteAccount);
  }

  Future<void> _onGetProfile(
    GetProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    final result = await getProfileUseCase(NoParams());

    await result.fold(
      (failure) {
        emit(ProfileError(failure.message));
      },
      (profileResponse) async {
        final data = profileResponse.data;
        if (data != null) {
          if (data.name.isNotEmpty) {
            await SecureStorage.saveCustomerName(data.name);
          }
          if (data.email.isNotEmpty) {
            await SecureStorage.saveCustomerEmail(data.email);
          }
          if (data.contact.isNotEmpty) {
            await SecureStorage.saveCustomerContact(data.contact);
          }
          if (data.alternateNumber != null) {
            await SecureStorage.saveCustomerAlternateContact(
              data.alternateNumber!,
            );
          }
          if (data.profileImage != null && data.profileImage!.isNotEmpty) {
            profileImageNotifier.value = data.profileImage;
            await SecureStorage.saveCustomerProfileImage(data.profileImage!);
          }
        }

        emit(ProfileLoaded(profileResponse));
      },
    );
  }

  Future<void> _onUpdateProfile(
    UpdateProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    final result = await updateProfileUseCase(
      UpdateProfileParams(
        name: event.name,
        email: event.email,
        contact: event.contact,
        alternateNumber: event.alternateNumber,
        profileImage: event.profileImage,
      ),
    );

    await result.fold(
      (failure) {
        emit(ProfileError(failure.message));
      },
      (profile) async {
        await SecureStorage.saveCustomerName(profile.name);
        await SecureStorage.saveCustomerEmail(profile.email);
        await SecureStorage.saveCustomerContact(profile.contact);
        if (profile.alternateNumber != null) {
          await SecureStorage.saveCustomerAlternateContact(
            profile.alternateNumber!,
          );
        }

        if (profile.profileImage != null && profile.profileImage!.isNotEmpty) {
          profileImageNotifier.value = profile.profileImage;
          await SecureStorage.saveCustomerProfileImage(profile.profileImage!);
        }

        emit(ProfileUpdateSuccess(profile, profile.message ?? 'Profile updated successfully'));
      },
    );
  }

  Future<void> _onDeleteAccount(
    DeleteAccountEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    final result = await deleteAccountUseCase(NoParams());

    await result.fold(
      (failure) {
        emit(ProfileError(failure.message));
      },
      (message) async {
        await SecureStorage.clearAll();
        emit(ProfileDeleteSuccess(message));
      },
    );
  }
}

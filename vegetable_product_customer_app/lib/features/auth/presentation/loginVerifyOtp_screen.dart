import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

import '../../../config/injector_conf.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../routes/app_route_path.dart';
import '../../address/bloc/address_bloc.dart';
import '../../address/bloc/address_event.dart';
import '../../wishlist/bloc/wishlist_bloc.dart';
import '../../wishlist/bloc/wishlist_event.dart';
import '../bloc/auth_verify/auth_verify_bloc.dart';
import '../bloc/auth_verify/auth_verify_event.dart';
import '../bloc/auth_verify/auth_verify_state.dart';
import '../bloc/login_blocs/login_bloc/sendOtp_bloc.dart';
import '../bloc/login_blocs/login_bloc/sendOtp_event.dart';
import '../bloc/login_blocs/login_bloc/sendOtp_state.dart';
import '../bloc/login_blocs/verifyOtp_bloc/verifyOtp_bloc.dart';
import '../bloc/login_blocs/verifyOtp_bloc/verifyOtp_event.dart';
import '../bloc/login_blocs/verifyOtp_bloc/verifyOtp_state.dart';

class LoginVerifyOtpScreen extends StatefulWidget {
  final String mobile;
  final String? provider;
  final String? verificationId;

  const LoginVerifyOtpScreen({
    super.key,
    required this.mobile,
    this.provider,
    this.verificationId,
  });

  @override
  State<LoginVerifyOtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<LoginVerifyOtpScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  bool _isVerifying = false;

  final TextEditingController pinController = TextEditingController();
  final FocusNode pinFocusNode = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fade = Tween(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    pinController.dispose();
    pinFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  String getOtp() {
    return pinController.text;
  }

  Future<void> _saveUserDataAndNavigate(BuildContext context, dynamic data) async {
    try {
      if (data.accessToken != null && data.accessToken!.isNotEmpty) {
        await SecureStorage.saveAccessToken(data.accessToken!);
      }
      if (data.refreshToken != null && data.refreshToken!.isNotEmpty) {
        await SecureStorage.saveRefreshToken(data.refreshToken!);
      }
      if (data.customer != null) {
        await SecureStorage.saveCustomerId(data.customer!.id);
        await SecureStorage.saveCustomerName(data.customer!.name);
        await SecureStorage.saveCustomerContact(data.customer!.contact);
        await SecureStorage.saveCustomerEmail(data.customer!.email);
        await SecureStorage.saveCustomerUuid(data.customer!.uuId);
      }

      NoficationService.updateTokenOnServer();

      logger.i('✅ LoginVerifyOtp: Login successful — navigating to home');
      if (context.mounted) {
        context.read<WishlistBloc>().add(FetchWishlist());
        context.read<AddressBloc>().add(FetchAddressList());
        context.go(AppRoutePath.home);
      }
    } catch (e) {
      logger.e('❌ LoginVerifyOtp: STORAGE ERROR — $e');
    }
  }

  Future<void> _handleOtpSubmit(BuildContext context) async {
    final otp = getOtp().trim();
    if (otp.length != 6) {
      SnackbarUtils.showErrorSnackbar(context, "Please enter valid 6-digit OTP");
      return;
    }

    final provider = widget.provider?.toLowerCase().trim();
    logger.i('🔐 LoginVerifyOtp: Submit tapped for provider: $provider');

    if (provider == 'firebase') {
      if (widget.verificationId == null || widget.verificationId!.isEmpty) {
        SnackbarUtils.showErrorSnackbar(
          context,
          "Verification session invalid. Please resend OTP.",
        );
        return;
      }
      setState(() => _isVerifying = true);
      try {
        logger.i('🔥 LoginVerifyOtp: Verifying OTP with Firebase SDK...');
        final userCredential = await getIt<FirebaseAuthService>().signInWithOtp(
          verificationId: widget.verificationId!,
          smsCode: otp,
        );

        final idToken = await userCredential.user?.getIdToken();
        if (idToken != null && idToken.isNotEmpty) {
          logger.i('✅ LoginVerifyOtp: Firebase ID token retrieved — calling /auth/verify API');
          if (context.mounted) {
            context.read<AuthVerifyBloc>().add(
                  AuthVerifyRequested(idToken: idToken),
                );
          }
        } else {
          logger.e('❌ LoginVerifyOtp: Failed to obtain Firebase ID token');
          if (mounted) {
            setState(() => _isVerifying = false);
            SnackbarUtils.showErrorSnackbar(
              context,
              "Failed to retrieve Firebase ID token",
            );
          }
        }
      } on FirebaseAuthException catch (e) {
        final errorMsg = FirebaseAuthService.mapFirebaseAuthException(e);
        logger.e('❌ LoginVerifyOtp: Firebase sign-in failed: $errorMsg');
        if (mounted) {
          setState(() => _isVerifying = false);
          SnackbarUtils.showErrorSnackbar(context, errorMsg);
        }
      } catch (e) {
        logger.e('❌ LoginVerifyOtp: Unexpected error during Firebase OTP verify: $e');
        if (mounted) {
          setState(() => _isVerifying = false);
          SnackbarUtils.showErrorSnackbar(context, e.toString());
        }
      }
    } else {
      // Msgclub or fallback
      setState(() => _isVerifying = true);
      final formattedPhone = widget.mobile.startsWith('+91')
          ? widget.mobile
          : '+91${widget.mobile}';
      logger.i('📱 LoginVerifyOtp: Calling /auth/verify for msgclub with $formattedPhone');
      context.read<AuthVerifyBloc>().add(
            AuthVerifyRequested(
              phoneNumber: formattedPhone,
              otp: otp,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthVerifyBloc, AuthVerifyState>(
          listener: (context, state) async {
            if (state is AuthVerifySuccess) {
              if (mounted) {
                setState(() => _isVerifying = false);
              }
              final data = state.data;
              if (data.isNewUser) {
                logger.i(
                  '👤 LoginVerifyOtp: New user detected (is_new_user: true) — navigating to registration screen',
                );
                if (context.mounted) {
                  final phone = data.phoneNumber ?? widget.mobile;
                  context.push(
                    AppRoutePath.signup,
                    extra: phone,
                  );
                }
                return;
              }

              // Existing User (is_new_user: false)
              try {
                if (data.accessToken != null && data.accessToken!.isNotEmpty) {
                  await SecureStorage.saveAccessToken(data.accessToken!);
                }
                if (data.user != null) {
                  final user = data.user!;
                  if (user.id != null) await SecureStorage.saveCustomerId(user.id!);
                  if (user.name != null) await SecureStorage.saveCustomerName(user.name!);
                  if (user.contact != null) await SecureStorage.saveCustomerContact(user.contact!);
                  if (user.email != null) await SecureStorage.saveCustomerEmail(user.email!);
                  if (user.uuId != null) await SecureStorage.saveCustomerUuid(user.uuId!);
                }

                NoficationService.updateTokenOnServer();

                logger.i('✅ LoginVerifyOtp: Auth verify successful — navigating to home');
                if (context.mounted) {
                  context.read<WishlistBloc>().add(FetchWishlist());
                  context.read<AddressBloc>().add(FetchAddressList());
                  context.go(AppRoutePath.home);
                }
              } catch (e) {
                logger.e('❌ LoginVerifyOtp: Storage error — $e');
              }
            }

            if (state is AuthVerifyFailure) {
              if (mounted) {
                setState(() => _isVerifying = false);
              }
              SnackbarUtils.showErrorSnackbar(context, state.error);
            }
          },
        ),
        BlocListener<SendOtpBloc, SendOtpState>(
          listener: (context, state) {
            if (state is SendOtpLoading) {
              logger.i('🔐 LoginVerifyOtp: Resending OTP to ${widget.mobile}...');
            }
            if (state is SendOtpSuccess) {
              logger.i('✅ LoginVerifyOtp: OTP resent successfully!');
              SnackbarUtils.showSuccessSnackbar(context, state.message);
            }
            if (state is SendOtpFailure) {
              logger.e('❌ LoginVerifyOtp: OTP resend failed — ${state.error}');
              SnackbarUtils.showErrorSnackbar(context, state.error);
            }
          },
        ),
        BlocListener<VerifyOtpBloc, VerifyOtpState>(
          listener: (context, state) {
            if (state is VerifyOtpFailure) {
              SnackbarUtils.showErrorSnackbar(context, state.error);
              return;
            }
            if (state is VerifyOtpSuccess) {
              final data = state.data.data;
              if (data != null) {
                if (data.isExist == false) {
                  logger.i(
                    '👤 LoginVerifyOtp: User does not exist (is_exist: false) — navigating to registration screen',
                  );
                  final mobileNumber = (data.mobile != null && data.mobile!.isNotEmpty)
                      ? data.mobile!
                      : widget.mobile;
                  context.push(
                    AppRoutePath.signup,
                    extra: mobileNumber,
                  );
                  return;
                }

                _saveUserDataAndNavigate(context, data);
              }
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isSmall = constraints.maxHeight < 600;
            final bgHeight = isSmall ? 340.0 : 380.0;
            final cardTop = isSmall ? 180.0 : 220.0;

            return SingleChildScrollView(
              child: Stack(
                children: [
                  /// 🔥 TOP GRADIENT
                  Container(
                    height: bgHeight,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.deepOrange, Colors.orange],
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(40),
                        bottomRight: Radius.circular(40),
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            const Text(
                              "Verify OTP",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  /// 🔥 CARD
                  Padding(
                    padding: EdgeInsets.only(top: cardTop, left: 24, right: 24),
                    child: FadeTransition(
                      opacity: _fade,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            RichText(
                              text: TextSpan(
                                text: "Enter OTP sent to ",
                                style: TextStyle(
                                  fontSize: 17,
                                  color: Colors.black.withValues(alpha: 0.7),
                                ),
                                children: [
                                  TextSpan(
                                    text: widget.mobile,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            Pinput(
                              length: 6,
                              controller: pinController,
                              focusNode: pinFocusNode,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              defaultPinTheme: PinTheme(
                                width: 45,
                                height: 50,
                                textStyle: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                              ),
                              focusedPinTheme: PinTheme(
                                width: 45,
                                height: 50,
                                textStyle: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.deepOrange, width: 2),
                                ),
                              ),
                              submittedPinTheme: PinTheme(
                                width: 45,
                                height: 50,
                                textStyle: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade400),
                                  color: Colors.grey.shade50,
                                ),
                              ),
                            ),

                            const SizedBox(height: 25),

                            /// 🔥 VERIFY BUTTON
                            BlocBuilder<AuthVerifyBloc, AuthVerifyState>(
                              builder: (context, authVerifyState) {
                                final isLoading =
                                    authVerifyState is AuthVerifyLoading || _isVerifying;

                                return SizedBox(
                                  width: double.infinity,
                                  height: 55,
                                  child: ElevatedButton(
                                    onPressed: isLoading
                                        ? null
                                        : () => _handleOtpSubmit(context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepOrange,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: isLoading
                                        ? const CircularProgressIndicator(
                                            color: Colors.white,
                                          )
                                        : const Text(
                                            "Continue",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 25),

                            /// 🔥 RESEND OPTIONS
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                ),
                                children: [
                                  const TextSpan(
                                    text: "Didn't receive it? ",
                                  ),
                                  TextSpan(
                                    text: "Resend OTP",
                                    style: const TextStyle(
                                      color: Colors.orange,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        logger.i('📱 LoginVerifyOtp: Resending OTP to ${widget.mobile}');
                                        context.read<SendOtpBloc>().add(
                                              SendOtpButtonPressed(widget.mobile),
                                            );
                                      },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

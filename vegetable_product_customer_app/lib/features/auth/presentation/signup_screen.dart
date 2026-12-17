import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../routes/app_route_path.dart';
import '../../address/bloc/address_bloc.dart';
import '../../address/bloc/address_event.dart';
import '../../wishlist/bloc/wishlist_bloc.dart';
import '../../wishlist/bloc/wishlist_event.dart';
import '../bloc/signup_blocs/signup_bloc/signup_bloc.dart';
import '../bloc/signup_blocs/signup_bloc/signup_event.dart';
import '../bloc/signup_blocs/signup_bloc/signup_state.dart';

class SignupScreen extends StatefulWidget {
  final String? initialMobile;
  const SignupScreen({super.key, this.initialMobile});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final mobileController = TextEditingController();

  void _initMobileNumber() {
    if (widget.initialMobile != null && widget.initialMobile!.isNotEmpty) {
      String cleanMobile = widget.initialMobile!.trim();
      if (cleanMobile.startsWith('+91')) {
        cleanMobile = cleanMobile.substring(3).trim();
      } else if (cleanMobile.length > 10) {
        cleanMobile = cleanMobile.substring(cleanMobile.length - 10);
      }
      mobileController.text = cleanMobile;
      logger.i('📝 SignupScreen: Set mobileController.text = "$cleanMobile"');
    }
  }

  @override
  void initState() {
    super.initState();
    logger.i('📝 SignupScreen: initState (initialMobile=${widget.initialMobile})');
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();

    _initMobileNumber();
  }

  @override
  void didUpdateWidget(SignupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMobile != oldWidget.initialMobile) {
      _initMobileNumber();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RegisterBloc, RegisterState>(
      listener: (context, state) async {
        logger.d('📝 SignupScreen: BlocState → ${state.runtimeType}');
        if (state is RegisterSuccess) {
          logger.i('✅ SignupScreen: Registration successful — navigating to home');
          SnackbarUtils.showSuccessSnackbar(
            context,
            state.message.isNotEmpty ? state.message : 'Registration successful!',
          );

          final data = state.model.data;
          if (data != null) {
            if (data.accessToken.isNotEmpty) {
              await SecureStorage.saveAccessToken(data.accessToken);
            }
            if (data.refreshToken.isNotEmpty) {
              await SecureStorage.saveRefreshToken(data.refreshToken);
            }
            if (data.customer != null) {
              await SecureStorage.saveCustomerId(data.customer!.id);
              await SecureStorage.saveCustomerName(data.customer!.name);
              await SecureStorage.saveCustomerContact(data.customer!.contact);
              await SecureStorage.saveCustomerEmail(data.customer!.email);
              await SecureStorage.saveCustomerUuid(data.customer!.uuId);
            }
          }

          NoficationService.updateTokenOnServer();

          if (context.mounted) {
            context.read<WishlistBloc>().add(FetchWishlist());
            context.read<AddressBloc>().add(FetchAddressList());
            context.go(AppRoutePath.home);
          }
        }
        if (state is RegisterFailure) {
          logger.e('❌ SignupScreen: Registration failed — ${state.error}');
          _showError(state.error);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isSmallScreen = constraints.maxHeight < 600;
            final double bgHeight = isSmallScreen ? 300 : 340;
            final double cardTopPosition = isSmallScreen ? 160 : 200;

            return SingleChildScrollView(
              child: Stack(
                children: [
                  /// TOP GRADIENT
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
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: const [
                            SizedBox(height: 20),
                            Text(
                              'Create Account',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Enter details to continue',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  /// FORM CARD
                  Padding(
                    padding: EdgeInsets.only(
                      top: cardTopPosition,
                      left: 24,
                      right: 24,
                    ),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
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
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildField(
                                controller: nameController,
                                label: 'Full Name',
                                icon: Icons.person,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[a-zA-Z ]'),
                                  ),
                                ],
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Name required';
                                  }
                                  if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(value)) {
                                    return 'Use letters and spaces only';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              _buildField(
                                controller: emailController,
                                label: 'Email',
                                icon: Icons.email,
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value != null &&
                                      value.isNotEmpty &&
                                      !RegExp(
                                        r'^[^@]+@[^@]+\.[^@]+',
                                      ).hasMatch(value)) {
                                    return 'Invalid email';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              /// MOBILE
                              Builder(
                                builder: (context) {
                                  final bool isReadOnly = widget.initialMobile != null &&
                                      widget.initialMobile!.trim().isNotEmpty;

                                  return TextFormField(
                                    controller: mobileController,
                                    keyboardType: TextInputType.phone,
                                    maxLength: 10,
                                    readOnly: isReadOnly,
                                    enableInteractiveSelection: !isReadOnly,
                                    canRequestFocus: !isReadOnly,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Mobile required';
                                      }
                                      if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                                        return 'Enter valid number';
                                      }
                                      return null;
                                    },
                                    style: TextStyle(
                                      color: isReadOnly ? Colors.black87 : Colors.black,
                                      fontWeight: isReadOnly ? FontWeight.bold : FontWeight.normal,
                                    ),
                                    decoration: InputDecoration(
                                      counterText: '',
                                      labelText: 'Mobile Number',
                                      filled: isReadOnly,
                                      fillColor: isReadOnly
                                          ? const Color(0xFFF1F5F9)
                                          : Colors.white,
                                      prefixIcon: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          SizedBox(width: 12),
                                          Text(
                                            '+91',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          Text('|', style: TextStyle(color: Colors.grey)),
                                          SizedBox(width: 8),
                                        ],
                                      ),
                                      // suffixIcon: isReadOnly
                                      //     ? const Icon(
                                      //         Icons.lock_outline,
                                      //         size: 20,
                                      //         color: Colors.deepOrange,
                                      //       )
                                      //     : null,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 24),

                              /// SUBMIT BUTTON
                              BlocBuilder<RegisterBloc, RegisterState>(
                                builder: (context, state) {
                                  final isLoading = state is RegisterLoading;
                                  return SizedBox(
                                    width: double.infinity,
                                    height: 55,
                                    child: ElevatedButton(
                                      onPressed: isLoading ? null : _onSignup,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.deepOrange,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: isLoading
                                          ? const CircularProgressIndicator(
                                              color: Colors.white,
                                            )
                                          : const Text(
                                              'SIGN UP',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 20),

                              /// LOGIN LINK
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('Already have account? '),
                                  GestureDetector(
                                    onTap: () {
                                      logger.i(
                                        '📝 SignupScreen: "Login" tapped — going back',
                                      );
                                      context.pop();
                                    },
                                    child: const Text(
                                      'Login',
                                      style: TextStyle(
                                        color: Colors.deepOrange,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _onSignup() {
    final rawMobile = mobileController.text.trim();
    if (rawMobile.length != 10) {
      SnackbarUtils.showErrorSnackbar(
        context,
        'Please enter valid mobile number',
      );
      return;
    }
    final fullMobile = '+91$rawMobile';
    logger.i(
      '📝 SignupScreen: "SIGN UP" pressed — name="${nameController.text.trim()}", mobile="$fullMobile"',
    );
    context.read<RegisterBloc>().add(
      RegisterButtonPressed(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        mobile: fullMobile,
      ),
    );
  }

  void _showError(String msg) {
    SnackbarUtils.showErrorSnackbar(context, msg);
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/features/profile/bloc/profile_blocs/profile_bloc.dart';
import 'package:vegetable_product_app/features/wallet/bloc/wallet_bloc.dart';
import 'package:vegetable_product_app/features/wallet/bloc/wallet_event.dart';
import 'package:vegetable_product_app/features/wallet/bloc/wallet_state.dart';

import '../../../../routes/app_route_path.dart';
import '../../../../widgets/custom_bottom_nav_bar.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/utils/profile_image_notifier.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../bloc/profile_blocs/profile_event.dart';
import '../../bloc/profile_blocs/profile_state.dart';
import '../../../auth/bloc/logout/logout_bloc.dart';
import '../../../auth/bloc/logout/logout_event.dart';
import '../../../auth/bloc/logout/logout_state.dart';
import '../../../mainCetegories/bloc/mainCategories_bloc.dart';
import '../../../mainCetegories/bloc/mainCategories_event.dart';
import '../../../mainCetegories/bloc/mainCategories_state.dart';
import './edit_profile.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../../../core/utils/app_share_helper.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = "";
  String _email = "";
  String _contact = "";
  String _alternateNumber = "";
  bool _isUserLoading = true;
  late final WalletBloc _walletBloc;
  late final MainCategoriesBloc _mainCategoriesBloc;

  @override
  void initState() {
    super.initState();
    _walletBloc = getIt<WalletBloc>()..add(FetchWalletSummary());
    _mainCategoriesBloc = getIt<MainCategoriesBloc>()
      ..add(FetchMainCategories());
    logger.i("👤 ProfileScreen: Initializing");
    _loadUserData();
  }

  @override
  void dispose() {
    // Note: _mainCategoriesBloc and _walletBloc are singletons managed by GetIt,
    // do not close them here as they are shared across screens.
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final name = await SecureStorage.getCustomerName();
    final email = await SecureStorage.getCustomerEmail();
    final contact = await SecureStorage.getCustomerContact();
    final altContact = await SecureStorage.getCustomerAlternateContact();

    if (mounted) {
      setState(() {
        _name = name ?? "User";
        _email = email ?? "";
        _contact = contact ?? "";
        _alternateNumber = altContact ?? "";
        _isUserLoading = false;
      });
      logger.d("👤 ProfileScreen: User data loaded for $_name");
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ProfileBloc>(),
      child: BlocListener<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state is ProfileDeleteSuccess) {
            logger.i('👤 ProfileScreen: Account deleted — navigating to login');
            context.go(AppRoutePath.login);
          } else if (state is ProfileError) {
            if (state.message.contains('Unauthorized') ||
                state.message.contains('401') ||
                state.message.contains('Token expired')) {
              SecureStorage.clearAll().then((_) {
                if (context.mounted) {
                  context.go(AppRoutePath.login);
                }
              });
            } else {
              SnackbarUtils.showErrorSnackbar(context, state.message);
            }
          }
        },
        child: Builder(
          builder: (innerContext) {
            return Scaffold(
              backgroundColor: const Color(0xFFF7F8FA),
              appBar: AppBar(
                backgroundColor: Colors.white,
                title: Text(
                  'My Account',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 18.sp,
                  ),
                ),
                centerTitle: true,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    context.go(AppRoutePath.home);
                  },
                ),
              ),

              body: PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (didPop) return;
                  context.go(AppRoutePath.home);
                },
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ================= USER HEADER =================
                      Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.w),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            ValueListenableBuilder<String?>(
                              valueListenable: profileImageNotifier,
                              builder: (context, imagePath, _) {
                                final hasImage =
                                    imagePath != null && imagePath.isNotEmpty;
                                return Container(
                                  width: 64.w,
                                  height: 64.w,
                                  decoration: BoxDecoration(
                                    color: hasImage
                                        ? Colors.grey[200]
                                        : const Color(0xFFFC8019),
                                    shape: BoxShape.circle,
                                  ),
                                  child: hasImage
                                      ? ClipOval(
                                          child: imagePath.startsWith('http')
                                              ? Image.network(
                                                  imagePath,
                                                  width: 64.w,
                                                  height: 64.w,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      const Icon(
                                                        Icons.person,
                                                        size: 36,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Image.file(
                                                  File(imagePath),
                                                  width: 64.w,
                                                  height: 64.w,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      const Icon(
                                                        Icons.person,
                                                        size: 36,
                                                        color: Colors.white,
                                                      ),
                                                ),
                                        )
                                      : const Center(
                                          child: Icon(
                                            Icons.person,
                                            color: Colors.white,
                                            size: 36,
                                          ),
                                        ),
                                );
                              },
                            ),
                            SizedBox(width: 16.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _isUserLoading
                                      ? ShimmerPlaceholder.rounded(
                                          height: 18.h,
                                          width: 120.w,
                                          borderRadius: 4.w,
                                          baseColor: Colors.white.withValues(
                                            alpha: 0.3,
                                          ),
                                          highlightColor: Colors.white
                                              .withValues(alpha: 0.15),
                                        )
                                      : Text(
                                          _name,
                                          style: TextStyle(
                                            fontSize: 18.sp,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                  SizedBox(height: 6.h),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.phone,
                                        size: 14.w,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(width: 6.w),
                                      _isUserLoading
                                          ? ShimmerPlaceholder.rounded(
                                              height: 13.h,
                                              width: 100.w,
                                              borderRadius: 4.w,
                                              baseColor: Colors.white
                                                  .withValues(alpha: 0.3),
                                              highlightColor: Colors.white
                                                  .withValues(alpha: 0.15),
                                            )
                                          : Text(
                                              _contact,
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 13.sp,
                                              ),
                                            ),
                                    ],
                                  ),
                                  if (_isUserLoading) ...[
                                    SizedBox(height: 4.h),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.mail_outline_rounded,
                                          size: 14.w,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(width: 6.w),
                                        ShimmerPlaceholder.rounded(
                                          height: 13.h,
                                          width: 140.w,
                                          borderRadius: 4.w,
                                          baseColor: Colors.white.withValues(
                                            alpha: 0.3,
                                          ),
                                          highlightColor: Colors.white
                                              .withValues(alpha: 0.15),
                                        ),
                                      ],
                                    ),
                                  ] else if (_email.isNotEmpty) ...[
                                    SizedBox(height: 4.h),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.mail_outline_rounded,
                                          size: 14.w,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(width: 6.w),
                                        Expanded(
                                          child: Text(
                                            _email,
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 13.sp,
                                            ),
                                            softWrap: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () async {
                                logger.i(
                                  "👤 ProfileScreen: Edit Profile clicked",
                                );
                                final updated = await showEditProfile(
                                  innerContext,
                                  name: _name,
                                  email: _email,
                                  contact: _contact,
                                  alternateNumber: _alternateNumber,
                                  imagePath: profileImageNotifier.value,
                                );
                                if (updated == true) {
                                  await _loadUserData();
                                }
                              },
                              child: Container(
                                width: 40.w,
                                height: 40.w,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_outlined,
                                  color: Color(0xFFFC8019),
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ================= WALLET CARD =================
                      BlocBuilder<WalletBloc, WalletState>(
                        bloc: _walletBloc,
                        builder: (context, walletState) {
                          final isWalletEnabled =
                              walletState is WalletDataState &&
                              walletState.summary?.walletSettings?.isEnabled ==
                                  true;

                          if (!isWalletEnabled) {
                            return const SizedBox.shrink();
                          }

                          return GestureDetector(
                            onTap: () {
                              logger.i("👤 ProfileScreen: Wallet Card clicked");
                              context.push(AppRoutePath.wallet);
                            },
                            child: Container(
                              margin: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 8.h,
                              ),
                              padding: EdgeInsets.all(20.w),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFC8019),
                                    Color(0xFFFFAB40),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFC8019)
                                        .withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Wallet Balance",
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                            fontSize: 13.sp,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        SizedBox(height: 6.h),
                                        BlocBuilder<WalletBloc, WalletState>(
                                          bloc: _walletBloc,
                                          builder: (context, state) {
                                            final isLoading =
                                                state is WalletInitial ||
                                                (state is WalletDataState &&
                                                    state.isSummaryLoading &&
                                                    state.summary == null);

                                            if (isLoading) {
                                              return ShimmerPlaceholder.rounded(
                                                height: 32.h,
                                                width: 140.w,
                                                borderRadius: 6.w,
                                                baseColor: Colors.white
                                                    .withValues(alpha: 0.3),
                                                highlightColor: Colors.white
                                                    .withValues(alpha: 0.15),
                                              );
                                            }

                                            final int points =
                                                (state is WalletDataState)
                                                ? (state
                                                          .summary
                                                          ?.walletBalancePoints ??
                                                      0)
                                                : 0;
                                            final double rupees =
                                                (state is WalletDataState)
                                                ? (state
                                                          .summary
                                                          ?.walletBalanceRupees ??
                                                      0.0)
                                                : 0.0;
                                            final String rupeesFormatted =
                                                (rupees ==
                                                    rupees.roundToDouble())
                                                ? rupees.toInt().toString()
                                                : rupees.toStringAsFixed(1);

                                            return FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.baseline,
                                                textBaseline:
                                                    TextBaseline.alphabetic,
                                                children: [
                                                  Text(
                                                    "$points Pts",
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 26.sp,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                  SizedBox(width: 8.w),
                                                  Text(
                                                    "(Worth ₹$rupeesFormatted)",
                                                    style: TextStyle(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.9,
                                                          ),
                                                      fontSize: 12.5.sp,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                        SizedBox(height: 12.h),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                "View History",
                                                style: TextStyle(
                                                  color: Colors.black87,
                                                  fontSize: 12.sp,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.chevron_right_rounded,
                                                color: Colors.black87,
                                                size: 14,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        width: 54.w,
                                        height: 54.w,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.18,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.account_balance_wallet_outlined,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                      SizedBox(height: 14.h),
                                      BlocBuilder<WalletBloc, WalletState>(
                                        bloc: _walletBloc,
                                        builder: (context, state) {
                                          double perPointAmount = 1.0;
                                          if (state is WalletDataState &&
                                              state.summary != null) {
                                            if (state
                                                        .summary!
                                                        .walletSettings
                                                        ?.perPointAmount !=
                                                    null &&
                                                state
                                                        .summary!
                                                        .walletSettings!
                                                        .perPointAmount >
                                                    0) {
                                              perPointAmount = state
                                                  .summary!
                                                  .walletSettings!
                                                  .perPointAmount;
                                            } else {
                                              final pts = state
                                                  .summary!
                                                  .walletBalancePoints;
                                              final rs = state
                                                  .summary!
                                                  .walletBalanceRupees;
                                              if (pts > 0 && rs > 0) {
                                                perPointAmount = rs / pts;
                                              }
                                            }
                                          }
                                          final String ppFormatted =
                                              (perPointAmount ==
                                                  perPointAmount
                                                      .roundToDouble())
                                              ? perPointAmount
                                                    .toInt()
                                                    .toString()
                                              : perPointAmount.toStringAsFixed(
                                                  2,
                                                );

                                          return Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 8.w,
                                              vertical: 4.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.2,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6.w),
                                              border: Border.all(
                                                color: Colors.white.withValues(
                                                  alpha: 0.35,
                                                ),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              "1 Pts = ₹$ppFormatted",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.sp,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      BlocBuilder<WalletBloc, WalletState>(
                        bloc: _walletBloc,
                        builder: (context, walletState) {
                          final isWalletEnabled =
                              walletState is WalletDataState &&
                              walletState.summary?.walletSettings?.isEnabled ==
                                  true;
                          return isWalletEnabled
                              ? SizedBox(height: 10.h)
                              : const SizedBox.shrink();
                        },
                      ),

                      // ================= QUICK ACTIONS =================
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Text(
                          'Quick Actions',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      SizedBox(height: 14.h),

                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child:
                            BlocBuilder<
                              MainCategoriesBloc,
                              MainCategoriesState
                            >(
                              bloc: _mainCategoriesBloc,
                              builder: (context, state) {
                                bool showWishlist = true;
                                if (state is MainCategoriesLoaded) {
                                  final activeCategories =
                                      (state.data.data ?? [])
                                          .where((c) => c.isActive)
                                          .toList();
                                  final hasOnlyFood =
                                      activeCategories.isNotEmpty &&
                                      activeCategories.every(
                                        (c) =>
                                            c.slug.trim().toLowerCase() ==
                                            'food',
                                      );
                                  showWishlist = !hasOnlyFood;
                                }

                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    _buildQuickAction(
                                      Icons.shopping_bag_outlined,
                                      "Orders",
                                      Colors.purple,
                                      Colors.purple.withValues(alpha: 0.08),
                                      () {
                                        logger.i(
                                          "👤 ProfileScreen: Orders clicked",
                                        );
                                        context.push(AppRoutePath.ordersList);
                                      },
                                    ),
                                    if (showWishlist) ...[
                                      SizedBox(width: 16.w),
                                      _buildQuickAction(
                                        Icons.favorite_border,
                                        "Wishlist",
                                        Colors.red,
                                        Colors.red.withValues(alpha: 0.08),
                                        () {
                                          logger.i(
                                            "👤 ProfileScreen: Wishlist clicked",
                                          );
                                          context.push(AppRoutePath.wishlist);
                                        },
                                      ),
                                    ],
                                    SizedBox(width: 16.w),
                                    _buildQuickAction(
                                      Icons.location_on_outlined,
                                      "Address",
                                      Colors.blue,
                                      Colors.blue.withValues(alpha: 0.08),
                                      () {
                                        logger.i(
                                          "👤 ProfileScreen: Navigating to Address List",
                                        );
                                        context.push(AppRoutePath.address);
                                      },
                                    ),
                                  ],
                                );
                              },
                            ),
                      ),

                      SizedBox(height: 20.h),

                      // ================= SUPPORT =================
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Text(
                          'Support',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.w),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildSettingsTile(
                              icon: Icons.headset_mic_outlined,
                              title: 'Help & Support',
                              subtitle: 'FAQs and support',
                              iconColor: Colors.purple,
                              bgColor: Colors.purple.withValues(alpha: 0.08),
                              onTap: () {
                                logger.i(
                                  "👤 ProfileScreen: Help & Support clicked",
                                );
                                context.push(AppRoutePath.helpAndSupport);
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.shield_outlined,
                              title: 'Privacy & Security',
                              subtitle: 'Manage your data',
                              iconColor: Colors.blue,
                              bgColor: Colors.blue.withValues(alpha: 0.08),
                              onTap: () {
                                logger.i(
                                  "👤 ProfileScreen: Privacy & Security clicked",
                                );
                                context.push(AppRoutePath.privacyAndSecurity);
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.description_outlined,
                              title: 'Refund Policy',
                              subtitle: 'Refund',
                              iconColor: Colors.green,
                              bgColor: Colors.green.withValues(alpha: 0.08),
                              onTap: () {
                                logger.i(
                                  "👤 ProfileScreen: Refund Policy clicked",
                                );
                                context.push(AppRoutePath.refundPolicy);
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.gavel_outlined,
                              title: 'Terms & Conditions',
                              subtitle: 'Terms of service',
                              iconColor: Colors.teal,
                              bgColor: Colors.teal.withValues(alpha: 0.08),
                              onTap: () {
                                logger.i(
                                  "👤 ProfileScreen: Terms & Conditions clicked",
                                );
                                context.push(AppRoutePath.termsAndConditions);
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.star_outline_rounded,
                              title: 'Rate Us',
                              subtitle: 'Share your feedback on Play Store',
                              iconColor: Colors.amber,
                              bgColor: Colors.amber.withValues(alpha: 0.08),
                              onTap: () {
                                logger.i(
                                  "👤 ProfileScreen: Rate Us clicked — opening Play Store",
                                );
                                _openStoreForRating();
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.share_outlined,
                              title: 'Share App',
                              subtitle: 'Share with friends & family',
                              iconColor: Colors.deepPurple,
                              bgColor: Colors.deepPurple.withValues(
                                alpha: 0.08,
                              ),
                              onTap: () {
                                logger.i("👤 ProfileScreen: Share App clicked");
                                _shareApp();
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.logout,
                              title: 'Logout',
                              subtitle: 'Sign out from this device',
                              iconColor: Colors.red,
                              bgColor: Colors.red.withValues(alpha: 0.08),
                              onTap: () {
                                _showLogoutDialog(innerContext);
                              },
                            ),
                            _divider(),
                            _buildSettingsTile(
                              icon: Icons.delete_outline,
                              title: 'Delete Account',
                              subtitle: 'Permanently remove account',
                              iconColor: Colors.red,
                              bgColor: Colors.red.withValues(alpha: 0.08),
                              onTap: () {
                                logger.w(
                                  "👤 ProfileScreen: Delete Account clicked",
                                );
                                _showDeleteAccountDialog(innerContext);
                              },
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 40.h),
                    ],
                  ),
                ),
              ),

              bottomNavigationBar: const CustomBottomNavBar(currentIndex: 3),
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuickAction(
    IconData icon,
    String label,
    Color iconColor,
    Color bgColor,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 76.w,
        height: 84.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.w),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 40.w,
              width: 40.w,
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 20.w),
            ),
            SizedBox(height: 8.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required Color bgColor,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 14,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            subtitle,
            style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade500),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: 20.w,
          color: Colors.grey.shade400,
        ),
        onTap: onTap,
      ),
    );
  }

  Future<void> _shareApp({String? appName, String? customShareText}) async {
    await AppShareHelper.shareApp(
      appName: appName,
      customShareText: customShareText,
    );
  }

  Future<void> _openStoreForRating() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final String packageName = packageInfo.packageName.trim().isNotEmpty
          ? packageInfo.packageName.trim()
          : 'com.nsdelivery.customer';

      final Uri marketUri = Uri.parse("market://details?id=$packageName");
      final Uri webUri = Uri.parse(
        "https://play.google.com/store/apps/details?id=$packageName",
      );

      if (Platform.isAndroid) {
        if (await canLaunchUrl(marketUri)) {
          await launchUrl(marketUri, mode: LaunchMode.externalApplication);
        } else if (await canLaunchUrl(webUri)) {
          await launchUrl(webUri, mode: LaunchMode.externalApplication);
        } else {
          await launchUrl(
            webUri,
            mode: LaunchMode.externalNonBrowserApplication,
          );
        }
      } else if (Platform.isIOS) {
        final Uri iosUri = Uri.parse(
          "https://apps.apple.com/app/id$packageName",
        );
        if (await canLaunchUrl(iosUri)) {
          await launchUrl(iosUri, mode: LaunchMode.externalApplication);
        } else if (await canLaunchUrl(webUri)) {
          await launchUrl(webUri, mode: LaunchMode.externalApplication);
        }
      } else {
        if (await canLaunchUrl(webUri)) {
          await launchUrl(webUri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      logger.e("👤 ProfileScreen: Failed to open Play Store for rating - $e");
    }
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return BlocProvider<LogoutBloc>(
          create: (_) => getIt<LogoutBloc>(),
          child: BlocConsumer<LogoutBloc, LogoutState>(
            listener: (context, state) async {
              if (state is LogoutSuccess) {
                logger.i("👤 Logout success: clearing local session");
                await SecureStorage.clearAll();
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (context.mounted) {
                  context.go(AppRoutePath.login);
                }
              } else if (state is LogoutFailure) {
                logger.e("❌ Logout failure: ${state.error}");
                SnackbarUtils.showErrorSnackbar(dialogContext, state.error);
              }
            },
            builder: (context, state) {
              final bool isLoading = state is LogoutLoading;
              return Dialog(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 🔴 Icon Circle
                      Container(
                        height: 70,
                        width: 70,
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.logout,
                          color: Colors.red,
                          size: 30,
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Title
                      Text(
                        "Confirm Logout",
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      SizedBox(height: 10.h),

                      // Subtitle
                      const Text(
                        "Are you sure you want to logout?\nYou will need to login again.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),

                      const SizedBox(height: 24),

                      // Buttons
                      Row(
                        children: [
                          // Cancel
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      Navigator.pop(dialogContext);
                                    },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text("Cancel"),
                            ),
                          ),

                          SizedBox(width: 12.w),

                          // Logout
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      logger.i("👤 Logout confirmed");
                                      context.read<LogoutBloc>().add(
                                        const LogoutButtonPressed(),
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                disabledBackgroundColor: Colors.red.withValues(
                                  alpha: 0.6,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : Text(
                                      "Logout",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 70,
      endIndent: 20,
      color: Colors.grey[200],
    );
  }

  void _showDeleteAccountDialog(BuildContext parentContext) {
    final profileBloc = parentContext.read<ProfileBloc>();

    showDialog(
      context: parentContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return BlocProvider.value(
          value: profileBloc,
          child: BlocConsumer<ProfileBloc, ProfileState>(
            listener: (context, state) {
              if (state is ProfileDeleteSuccess) {
                logger.i(
                  '👤 ProfileScreen: Account deleted — closing alert dialog',
                );
                if (Navigator.of(dialogContext).canPop()) {
                  Navigator.of(dialogContext).pop();
                }
              }
            },
            builder: (context, state) {
              final isLoading = state is ProfileLoading;

              return Dialog(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 70,
                        width: 70,
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_forever,
                          color: Colors.red,
                          size: 30,
                        ),
                      ),
                      SizedBox(height: 20.h),
                      const Text(
                        "Delete Account",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      const Text(
                        "This will permanently remove your\naccount and all your data.\nThis action cannot be undone.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isLoading
                                  ? null
                                  : () => Navigator.pop(dialogContext),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text("Cancel"),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      logger.i(
                                        "👤 Delete Account confirmed — dispatching event",
                                      );
                                      context.read<ProfileBloc>().add(
                                        DeleteAccountEvent(),
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                disabledBackgroundColor: Colors.red.withValues(
                                  alpha: 0.6,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: isLoading
                                  ? SizedBox(
                                      width: 20.w,
                                      height: 20.w,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      "Delete",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ProfileCandidateOrder {
  final String uuId;
  final DateTime createdAt;
  final bool isFood;

  _ProfileCandidateOrder({
    required this.uuId,
    required this.createdAt,
    required this.isFood,
  });
}

import 'package:vegetable_product_app/core/utils/location_service.dart';
import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';
import 'package:vegetable_product_app/features/auth/presentation/signup_screen.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_home_section_model.dart';
import 'package:vegetable_product_app/features/food_category/presentation/food_category_page.dart';
import 'package:vegetable_product_app/features/food_category/presentation/food_search_page.dart';
import 'package:vegetable_product_app/features/food_category/presentation/vender_entity_category_page.dart';
import 'package:vegetable_product_app/features/grocery_category/presentation/grocery_category_page.dart';
import 'package:vegetable_product_app/features/grocery_category/bloc/home_tabs_bloc.dart';
import 'package:vegetable_product_app/features/home/presentation/pages/home_page.dart';
import 'package:vegetable_product_app/features/slpash/presentation/page/splash_screen.dart';

import '../features/search/presentation/pages/combined_search_page.dart';
import '../features/search/bloc/search_bloc.dart';
import '../features/food_category/bloc/food_search/food_search_bloc.dart';
import '../features/mainCetegories/bloc/mainCategories_bloc.dart';
import '../features/mainCetegories/bloc/mainCategories_state.dart';
import '../config/injector_conf.dart';
import '../features/profile/presentation/page/raise_general_complaint_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../features/food_category/bloc/vendor_banner/vendor_banner_bloc.dart';
import '../features/food_category/bloc/vendor_banner/vendor_banner_event.dart';
import '../features/food_category/bloc/vendor_entity_category/vendor_entity_category_bloc.dart';
import '../features/food_category/bloc/vendor_entity_category/vendor_entity_category_event.dart';
import '../features/home/bloc/entity_category/entity_category_bloc.dart';
import '../features/home/bloc/grocery_category/grocery_category_bloc.dart';
import '../features/home/bloc/tag_products/tag_products_bloc.dart';
import '../features/home/bloc/sliders/sliders_bloc.dart';
import '../features/food_category/bloc/vendor_home_section/vendor_home_section_bloc.dart';
import '../features/food_category/bloc/vendor_home_section/vendor_home_section_event.dart';
import '../features/food_category/presentation/recommended_foods_page.dart';
import '../features/restaurant_details/bloc/restaurant_details_bloc.dart';
import '../features/auth/bloc/auth_initiate/auth_initiate_bloc.dart';
import '../features/auth/bloc/auth_verify/auth_verify_bloc.dart';
import '../features/auth/bloc/login_blocs/login_bloc/sendOtp_bloc.dart';
import '../features/auth/bloc/login_blocs/verifyOtp_bloc/verifyOtp_bloc.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/loginVerifyOtp_screen.dart';
import '../features/auth/presentation/regiVerify_otp.dart';
import '../features/auth/bloc/signup_blocs/regiVerifyOtp_blocs/regiVerifyOtp_bloc.dart';
import '../features/grocery_subCtegory/bloc/homePage/homePage_bloc.dart';
import '../features/grocery_subCtegory/bloc/categoryProducts/category_products_bloc.dart';
import '../features/grocery_subCtegory/bloc/categoryProducts/category_products_event.dart';
import '../features/grocery_subCtegory/presentation/grocery_subCategory_page.dart';
import '../remote/models/category_model/homePage_model.dart';
import '../remote/models/category_model/grocery_category_model.dart';
import './app_route_path.dart';
import '../features/profile/presentation/page/help_support_screen.dart';
import '../features/profile/presentation/page/raise_order_complaint_screen.dart';
import '../features/profile/presentation/page/support_ticket_details_screen.dart';
import '../features/profile/presentation/page/profile_screen.dart';
import '../features/profile/presentation/page/edit_profile.dart';
import '../features/profile/bloc/profile_blocs/profile_bloc.dart';
import '../features/profile/presentation/page/cms_page_screen.dart';
import '../features/profile/bloc/cms_page/cms_page_bloc.dart';
import '../features/cart/presentation/pages/cart_page.dart';
import '../features/cart/bloc/cart_bloc.dart';
import '../features/cart/bloc/food_cart_bloc.dart';
import '../features/address/presentation/pages/address_list_page.dart';
import '../features/address/presentation/pages/map_location_page.dart';
import '../features/address/presentation/pages/location_details_page.dart';
import '../features/address/presentation/pages/select_location_page.dart';
import '../features/restaurant_details/presentation/restaurant_details_page.dart';
import '../widgets/page_loading_wrapper.dart';
import '../features/auth/bloc/signup_blocs/signup_bloc/signup_bloc.dart';
import '../features/productDetails/presentation/product_details_page.dart';
import '../features/productDetails/bloc/product_details_bloc.dart';

import '../features/checkout/presentation/pages/success_page.dart';

import '../features/checkout/presentation/pages/order_tracking_page.dart';
import '../features/orders/presentation/pages/orders_list_page.dart';
import '../features/orders/presentation/pages/order_details_page.dart';
import '../features/orders/bloc/food_order_bloc.dart';
import '../features/wishlist/presentation/pages/wishlist_page.dart';
import '../features/profile/presentation/page/rating_screen.dart';
import '../features/orders/presentation/pages/order_history_page.dart';
import '../features/wallet/presentation/pages/wallet_page.dart';

import '../features/cart/data/cart_data.dart';

class AppRoutes {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static String initialRoute = AppRoutePath.login;
  late final GoRouter router;

  AppRoutes() {
    router = _createRouter();
  }

  GoRouter _createRouter() => GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: initialRoute,
    routes: [
      GoRoute(
        path: AppRoutePath.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutePath.home,
        pageBuilder: (context, state) {
          final fromCartStr = state.uri.queryParameters['fromCart'];
          final fromCart = fromCartStr == 'true';
          final isFoodStr = state.uri.queryParameters['isFood'];
          final isFood = isFoodStr == 'true';

          return CustomTransitionPage(
            key: state.pageKey,
            child: MultiBlocProvider(
              providers: [
                // ⚠️ Do NOT add events here — home_page.dart handles the initial fetch
                // to prevent duplicate API calls.
                BlocProvider<MainCategoriesBloc>.value(
                  value: getIt<MainCategoriesBloc>(),
                ),
                BlocProvider<EntityCategoryBloc>.value(
                  value: getIt<EntityCategoryBloc>(),
                ),
                BlocProvider<GroceryCategoryBloc>.value(
                  value: getIt<GroceryCategoryBloc>(),
                ),
                BlocProvider<HomeTagProductsBloc>(
                  create: (_) => getIt<HomeTagProductsBloc>(),
                ),
                BlocProvider<SlidersBloc>(create: (_) => getIt<SlidersBloc>()),
                BlocProvider<HomePageBloc>.value(value: getIt<HomePageBloc>()),
                BlocProvider<CategoryProductsBloc>(
                  create: (_) => getIt<CategoryProductsBloc>(),
                ),
                BlocProvider(create: (_) => getIt<VendorBannerBloc>()),
                BlocProvider(create: (_) => getIt<VendorEntityCategoryBloc>()),
                BlocProvider(create: (_) => getIt<VendorHomeSectionBloc>()),
              ],
              child: HomePage(fromCart: fromCart, isFood: isFood),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 140),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.search,
        pageBuilder: (context, state) {
          bool isFood = false;
          if (state.extra is bool) {
            isFood = state.extra as bool;
          } else if (state.extra is Map<String, dynamic>) {
            isFood = (state.extra as Map<String, dynamic>)['isFood'] == true;
          } else if (state.extra is String) {
            isFood = (state.extra as String).toLowerCase() == 'food';
          } else if (state.uri.queryParameters['type'] == 'food' ||
              state.uri.queryParameters['isFood'] == 'true') {
            isFood = true;
          }

          return CustomTransitionPage(
            key: state.pageKey,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SearchBloc>.value(value: getIt<SearchBloc>()),
                BlocProvider<FoodSearchBloc>(
                  create: (_) => getIt<FoodSearchBloc>(),
                ),
                BlocProvider<MainCategoriesBloc>.value(
                  value: getIt<MainCategoriesBloc>(),
                ),
              ],
              child: CombinedSearchPage(initialIsFood: isFood),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 140),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.foodSearch,
        builder: (context, state) => _safe(
          BlocProvider(
            create: (_) => getIt<FoodSearchBloc>(),
            child: const FoodSearchPage(),
          ),
          backgroundColor: Colors.white,
        ),
      ),
      GoRoute(
        path: AppRoutePath.restaurantDetails,
        builder: (context, state) {
          final item = state.extra as Map<String, dynamic>?;
          return _safe(
            BlocProvider(
              create: (_) => getIt<RestaurantDetailsBloc>(),
              child: RestaurantDetailsPage(item: item),
            ),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.login,
        builder: (context, state) => _safe(
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => getIt<SendOtpBloc>()),
              BlocProvider(create: (_) => getIt<AuthInitiateBloc>()),
            ],
            child: const LoginScreen(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutePath.regiVerifyOtp,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return _safe(
            MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => getIt<RegiVerifyOtpBloc>()),
                BlocProvider(create: (_) => getIt<RegisterBloc>()),
              ],
              child: RegiverifyOtp(
                name: extra['name'] as String? ?? '',
                email: extra['email'] as String? ?? '',
                mobile: extra['mobile'] as String? ?? '',
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.signup,
        builder: (context, state) {
          String? initialMobile;
          if (state.extra is String) {
            initialMobile = state.extra as String;
          } else if (state.extra is Map) {
            final map = state.extra as Map;
            initialMobile = (map['mobile'] ?? map['mobileNumber'])?.toString();
          }
          return _safe(
            BlocProvider(
              create: (_) => getIt<RegisterBloc>(),
              child: SignupScreen(initialMobile: initialMobile),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.otp,
        builder: (context, state) {
          String mobile = "";
          String? provider;
          String? verificationId;

          if (state.extra is String) {
            mobile = state.extra as String;
          } else if (state.extra is Map<String, dynamic>) {
            final extraMap = state.extra as Map<String, dynamic>;
            mobile = extraMap['mobile']?.toString() ?? "";
            provider = extraMap['provider']?.toString();
            verificationId = extraMap['verificationId']?.toString();
          }

          return _safe(
            MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => getIt<AuthVerifyBloc>()),
                BlocProvider(create: (_) => getIt<VerifyOtpBloc>()),
                BlocProvider(create: (_) => getIt<SendOtpBloc>()),
              ],
              child: LoginVerifyOtpScreen(
                mobile: mobile,
                provider: provider,
                verificationId: verificationId,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.profile,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ProfileScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 140),
        ),
      ),
      GoRoute(
        path: AppRoutePath.editProfile,
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return CustomTransitionPage(
            key: state.pageKey,
            child: BlocProvider(
              create: (_) => getIt<ProfileBloc>(),
              child: EditProfileScreen(
                initialName: extra['name'] as String? ?? '',
                initialEmail: extra['email'] as String? ?? '',
                initialContact: extra['contact'] as String? ?? '',
                initialAlternateNumber: extra['alternateNumber'] as String?,
                initialImagePath: extra['imagePath'] as String?,
              ),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 140),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.cart,
        pageBuilder: (context, state) {
          final isFood = state.extra as bool? ?? isFoodCart;
          final Widget child = MultiBlocProvider(
            providers: [
              BlocProvider<CartBloc>.value(
                value: isFood ? getIt<FoodCartBloc>() : getIt<CartBloc>(),
              ),
              BlocProvider<FoodOrderBloc>(
                create: (_) => getIt<FoodOrderBloc>(),
              ),
            ],
            child: CartPage(isFood: isFood),
          );

          return CustomTransitionPage(
            key: state.pageKey,
            child: child,
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 140),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.foodCategory,
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: _safe(
              MultiBlocProvider(
                providers: [
                  BlocProvider(
                    create: (_) {
                      final loc = locationService.locationNotifier.value;
                      return getIt<VendorBannerBloc>()..add(
                        FetchVendorBannersEvent(
                          lat: loc?.lat ?? 0.0,
                          lng: loc?.lng ?? 0.0,
                        ),
                      );
                    },
                  ),
                  BlocProvider(
                    create: (_) =>
                        getIt<VendorEntityCategoryBloc>()
                          ..add(FetchVendorEntityCategoriesEvent()),
                  ),
                  BlocProvider(
                    create: (_) {
                      final loc = locationService.locationNotifier.value;
                      return getIt<VendorHomeSectionBloc>()
                        ..add(const FetchVendorHomeSectionFiltersEvent())
                        ..add(
                          FetchVendorHomeSectionsEvent(
                            lat: loc?.lat ?? 0.0,
                            lng: loc?.lng ?? 0.0,
                          ),
                        );
                    },
                  ),
                ],
                child: const FoodCategoryPage(),
              ),
              backgroundColor: Colors.white,
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 500),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.entityCategoryVendors,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final uuid = extra['uuid'] as String? ?? '';
          final title = extra['title'] as String? ?? 'Outlets';
          return _safe(
            BlocProvider(
              create: (_) => getIt<VendorEntityCategoryBloc>(),
              child: VenderEntityCategoryPage(
                initialCategoryUuid: uuid,
                categoryName: title,
              ),
            ),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.recommendedFoodsList,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final items = extra['items'] as List<HomeSectionVendorItem>? ?? [];
          final title = extra['title'] as String? ?? 'Recommended Foods';
          return _safe(RecommendedFoodsPage(items: items, title: title));
        },
      ),
      GoRoute(
        path: AppRoutePath.groceryCategory,
        pageBuilder: (context, state) {
          String? mainCategorySlug;
          String? initialTabSlug;
          String? initialCategorySlug;

          if (state.extra is String) {
            mainCategorySlug = state.extra as String;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            mainCategorySlug = map['mainCategorySlug'] as String?;
            initialTabSlug = map['initialTabSlug'] as String?;
            initialCategorySlug = map['initialCategorySlug'] as String?;
          }

          if (mainCategorySlug == null || mainCategorySlug.isEmpty) {
            final mainCatState = getIt<MainCategoriesBloc>().state;
            if (mainCatState is MainCategoriesLoaded) {
              final activeCategories = (mainCatState.data.data ?? [])
                  .where((c) => c.isActive)
                  .toList();
              for (final c in activeCategories) {
                final s = c.slug.toLowerCase();
                final n = c.mainCategoryName.toLowerCase();
                if (s.contains('veg') ||
                    s.contains('grocery') ||
                    s.contains('mart') ||
                    n.contains('veg') ||
                    n.contains('grocery') ||
                    n.contains('mart')) {
                  mainCategorySlug = c.slug;
                  break;
                }
              }
              if ((mainCategorySlug == null || mainCategorySlug.isEmpty) &&
                  activeCategories.isNotEmpty) {
                mainCategorySlug = activeCategories.first.slug;
              }
            }
          }
          mainCategorySlug ??= 'mart';

          return CustomTransitionPage(
            key: state.pageKey,
            child: _safe(
              BlocProvider<HomeTabsBloc>(
                create: (context) => getIt<HomeTabsBloc>(),
                child: GroceryCategoryPage(
                  initialTabSlug: initialTabSlug,
                  initialCategorySlug: initialCategorySlug,
                  mainCategorySlug: mainCategorySlug,
                ),
              ),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 400),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.grocerySubCategory,
        pageBuilder: (context, state) {
          CategoryModel? category;
          if (state.extra is CategoryModel) {
            category = state.extra as CategoryModel;
          } else if (state.extra is GroceryCategoryModel) {
            final g = state.extra as GroceryCategoryModel;
            category = CategoryModel(
              id: g.id,
              categoryName: g.categoryName,
              slug: g.slug,
              categoryImage: g.categoryImage,
              uuId: g.uuId,
            );
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            category = CategoryModel(
              id: map['id'] as int?,
              categoryName: map['categoryName'] as String?,
              slug: map['slug'] as String?,
              categoryImage: map['categoryImage'] as String?,
              uuId: map['uuId'] as String?,
            );
          } else if (state.extra is String) {
            category = CategoryModel(slug: state.extra as String);
          }

          final cat =
              category ??
              CategoryModel(
                slug: 'fruits-and-vegetables',
                categoryName: 'Categories',
              );
          final loc = locationService.locationNotifier.value;
          final lat = loc?.lat ?? 0.0;
          final lng = loc?.lng ?? 0.0;

          return CustomTransitionPage(
            key: state.pageKey,
            child: _safe(
              BlocProvider<CategoryProductsBloc>(
                create: (context) => getIt<CategoryProductsBloc>()
                  ..add(
                    FetchProductsAndFiltersEvent(
                      categorySlug: cat.slug ?? '',
                      lat: lat,
                      lng: lng,
                      resetFilters: true,
                    ),
                  ),
                child: GrocerySubCategoryProductsPage(category: cat),
              ),
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 300),
          );
        },
      ),
      // GoRoute(
      //   path: AppRoutePath.hotDeals,
      //   builder: (context, state) =>
      //       const PageLoadingWrapper(child: HotDealsPage()),
      // ),
      GoRoute(
        path: AppRoutePath.address,
        builder: (context, state) {
          final extra = state.extra;
          bool fromCart = false;
          bool fromHome = false;
          if (extra is Map) {
            fromCart = extra['fromCart'] == true;
            fromHome = extra['fromHome'] == true;
          }
          return _safe(
            AddressListPage(fromCart: fromCart, fromHome: fromHome),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.selectLocation,
        builder: (context, state) =>
            _safe(const SelectLocationPage(), backgroundColor: Colors.white),
      ),
      GoRoute(
        path: AppRoutePath.mapLocation,
        builder: (context, state) {
          final extra = state.extra;
          bool fromCart = false;
          bool fromHome = false;
          bool fetchCurrentLocation = false;
          AddressModel? existingAddress;
          LatLng? initialPosition;
          String? initialAddress;
          String? initialCity;
          String? initialPincode;

          if (extra is Map) {
            fromCart = extra['fromCart'] == true;
            fromHome = extra['fromHome'] == true;
            fetchCurrentLocation = extra['fetchCurrentLocation'] == true;
            if (extra['existingAddress'] is AddressModel) {
              existingAddress = extra['existingAddress'] as AddressModel;
            }
            if (extra['initialPosition'] is LatLng) {
              initialPosition = extra['initialPosition'] as LatLng;
            }
            initialAddress = extra['initialAddress']?.toString();
            initialCity = extra['initialCity']?.toString();
            initialPincode = extra['initialPincode']?.toString();
          }

          return _safe(
            MapLocationPage(
              fromCart: fromCart,
              fromHome: fromHome,
              fetchCurrentLocation: fetchCurrentLocation,
              existingAddress: existingAddress,
              initialPosition: initialPosition,
              initialAddress: initialAddress,
              initialCity: initialCity,
              initialPincode: initialPincode,
            ),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.locationDetails,
        builder: (context, state) {
          final extra = state.extra;
          AddressModel? address;
          bool fromCart = false;
          bool fromHome = false;
          if (extra is AddressModel) {
            address = extra;
          } else if (extra is Map) {
            if (extra['address'] is AddressModel) {
              address = extra['address'] as AddressModel;
            }
            fromCart = extra['fromCart'] == true;
            fromHome = extra['fromHome'] == true;
          }
          return _safe(
            PageLoadingWrapper(
              child: LocationDetailsPage(
                address: address,
                fromCart: fromCart,
                fromHome: fromHome,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.productDetails,
        pageBuilder: (context, state) {
          String slug = "";
          int? variantId;
          List<dynamic>? productsList;
          int initialIndex = 0;

          if (state.extra is String) {
            slug = state.extra as String;
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            slug = map['slug'] as String? ?? "";
            variantId = map['variantId'] as int?;
            productsList = map['products'] as List<dynamic>?;
            initialIndex = map['initialIndex'] as int? ?? 0;
          }

          return CustomTransitionPage(
            key: state.pageKey,
            opaque: false,
            barrierDismissible: true,
            barrierColor: Colors.black.withValues(alpha: 0.75),
            child: _safe(
              BlocProvider(
                create: (context) => getIt<ProductDetailsBloc>(),
                child: ProductDetailsPage(
                  slug: slug,
                  initialVariantId: variantId,
                  productsList: productsList,
                  initialIndex: initialIndex,
                ),
              ),
              backgroundColor: Colors.transparent,
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(
                    opacity: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOut,
                    ),
                    child: SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: const Offset(0, 0.05),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                      child: child,
                    ),
                  );
                },
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.success,
        builder: (context, state) {
          final isFoodOrder = state.extra as bool? ?? false;
          return _safe(
            SuccessPage(isFoodOrder: isFoodOrder),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.orderTracking,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return _safe(
            PageLoadingWrapper(
              child: OrderTrackingPage(
                storeLocation: LatLng(
                  extra['storeLat'] as double? ?? 0.0,
                  extra['storeLng'] as double? ?? 0.0,
                ),
                deliveryLocation: LatLng(
                  extra['deliveryLat'] as double? ?? 0.0,
                  extra['deliveryLng'] as double? ?? 0.0,
                ),
                storeName: extra['storeName'] as String? ?? 'Store',
                deliveryName: extra['deliveryName'] as String? ?? 'Delivery',
                orderId: extra['orderId'] as String? ?? '',
                isFood: extra['isFood'] as bool? ?? true,
              ),
            ),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.ordersList,
        builder: (context, state) => _safe(const OrdersListPage()),
      ),
      GoRoute(
        path: AppRoutePath.orderDetails,
        builder: (context, state) {
          final extra = state.extra;
          final String orderId;
          final bool isFood;
          if (extra is Map<String, dynamic>) {
            orderId = extra['orderId'] as String? ?? '';
            isFood = extra['isFood'] as bool? ?? false;
          } else {
            orderId = extra as String? ?? '';
            isFood = false;
          }
          return _safe(OrderDetailsPage(orderId: orderId, isFood: isFood));
        },
      ),
      GoRoute(
        path: AppRoutePath.wishlist,
        builder: (context, state) => _safe(const WishlistPage()),
      ),
      GoRoute(
        path: AppRoutePath.ratingScreen,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final orderId = extra?['orderId'] as String? ?? '';
          final isFood = extra?['isFood'] as bool? ?? false;
          return _safe(
            PageLoadingWrapper(
              child: RatingScreen(orderId: orderId, isFood: isFood),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.orderHistory,
        builder: (context, state) =>
            _safe(const PageLoadingWrapper(child: OrderHistoryPage())),
      ),
      GoRoute(
        path: AppRoutePath.wallet,
        builder: (context, state) =>
            _safe(const WalletPage(), backgroundColor: Colors.white),
      ),
      GoRoute(
        path: AppRoutePath.helpAndSupport,
        builder: (context, state) =>
            _safe(const HelpSupportScreen(), backgroundColor: Colors.white),
      ),
      GoRoute(
        path: AppRoutePath.raiseOrderComplaint,
        builder: (context, state) => _safe(
          const RaiseOrderComplaintScreen(),
          backgroundColor: Colors.white,
        ),
      ),
      GoRoute(
        path: AppRoutePath.raiseGeneralComplaint,
        builder: (context, state) => _safe(
          const RaiseGeneralComplaintScreen(),
          backgroundColor: Colors.white,
        ),
      ),
      GoRoute(
        path: '${AppRoutePath.supportTicketDetails}/:ticketNumber',
        builder: (context, state) {
          final ticketNumber = state.pathParameters['ticketNumber'] ?? '';
          return _safe(
            SupportTicketDetailsScreen(ticketNumber: ticketNumber),
            backgroundColor: Colors.white,
          );
        },
      ),
      GoRoute(
        path: AppRoutePath.privacyAndSecurity,
        builder: (context, state) => _safe(
          BlocProvider(
            create: (context) => getIt<CmsPageBloc>(),
            child: const CmsPageScreen(pageKey: 'privacy'),
          ),
          backgroundColor: Colors.white,
        ),
      ),
      GoRoute(
        path: AppRoutePath.refundPolicy,
        builder: (context, state) => _safe(
          BlocProvider(
            create: (context) => getIt<CmsPageBloc>(),
            child: const CmsPageScreen(pageKey: 'refund'),
          ),
          backgroundColor: Colors.white,
        ),
      ),
      GoRoute(
        path: AppRoutePath.termsAndConditions,
        builder: (context, state) => _safe(
          BlocProvider(
            create: (context) => getIt<CmsPageBloc>(),
            child: const CmsPageScreen(pageKey: 'terms'),
          ),
          backgroundColor: Colors.white,
        ),
      ),
    ],
  );

  Widget _safe(Widget child, {Color? backgroundColor}) {
    return Builder(
      builder: (context) {
        return Container(
          color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
          child: SafeArea(top: false, bottom: true, child: child),
        );
      },
    );
  }
}

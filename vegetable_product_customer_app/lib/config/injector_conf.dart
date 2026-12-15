import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../core/api/api/api_helper.dart';
import '../core/api/api/api_interceptor.dart';
import '../core/connectivity/connectivity_bloc.dart';
import '../core/services/payment_gateway/payment_gateway_service.dart';
import '../core/services/payment_gateway/phonepe_service.dart';
import '../core/services/payment_gateway/cashfree_service.dart';
import '../core/services/payment_orchestrator_service.dart';
import '../core/services/cashfree_payment_service.dart';
import '../core/services/phonepe_payment_service.dart';
import '../core/services/firebase_auth_service.dart';
import '../routes/routes.dart';

import '../remote/datasource/auth_remote_datasource.dart';
import '../remote/repositories/repository_impl.dart';

// Usecases & Blocs
import '../features/address/bloc/address_bloc.dart';
import '../features/address/bloc/places_bloc.dart';
import '../features/address/domain/usecase/address_usecases.dart';
import '../features/address/domain/usecase/places_usecases.dart';
import '../features/auth/bloc/auth_initiate/auth_initiate_bloc.dart';
import '../features/auth/bloc/auth_verify/auth_verify_bloc.dart';
import '../features/auth/bloc/login_blocs/login_bloc/sendOtp_bloc.dart';
import '../features/auth/bloc/login_blocs/verifyOtp_bloc/verifyOtp_bloc.dart';
import '../features/auth/bloc/signup_blocs/regiVerifyOtp_blocs/regiVerifyOtp_bloc.dart';
import '../features/auth/bloc/signup_blocs/signup_bloc/signup_bloc.dart';
import '../features/auth/domain/usecase/auth_initiate_usecase.dart';
import '../features/auth/domain/usecase/auth_verify_usecase.dart';
import '../features/auth/domain/usecase/regiVerifyOtp_usecase.dart';
import '../features/auth/domain/usecase/register_usecase.dart';
import '../features/auth/domain/usecase/sendOtp_usecase.dart';
import '../features/auth/domain/usecase/verifyOtp_usecase.dart';
import '../features/auth/domain/usecase/logout_usecase.dart';
import '../features/auth/bloc/logout/logout_bloc.dart';
import '../features/cart/bloc/cart_bloc.dart';
import '../features/cart/bloc/food_cart_bloc.dart';
import '../features/cart/domain/usecase/cart_usecases.dart';
import '../features/checkout/bloc/checkout_bloc.dart';
import '../features/food_category/bloc/food_item_search/food_item_search_bloc.dart';
import '../features/food_category/bloc/food_search/food_search_bloc.dart';
import '../features/food_category/bloc/vendor_banner/vendor_banner_bloc.dart';
import '../features/food_category/bloc/vendor_entity_category/vendor_entity_category_bloc.dart';
import '../features/food_category/bloc/vendor_home_section/vendor_home_section_bloc.dart';
import '../features/food_category/data/domain/usecase/get_vendor_banners_usecase.dart';
import '../features/food_category/data/domain/usecase/get_vendor_entity_categories_usecase.dart';
import '../features/food_category/data/domain/usecase/get_vendor_entity_category_filters_usecase.dart';
import '../features/food_category/data/domain/usecase/get_vendor_home_section_filters_usecase.dart';
import '../features/food_category/data/domain/usecase/get_vendor_home_sections_usecase.dart';
import '../features/food_category/data/domain/usecase/search_food_usecase.dart';
import '../features/food_category/data/domain/usecase/search_web_vendors_usecase.dart';
import '../features/grocery_subCtegory/bloc/categoryProducts/category_products_bloc.dart';
import '../features/grocery_subCtegory/bloc/homePage/homePage_bloc.dart';
import '../features/grocery_subCtegory/usecases/get_category_filters_usecase.dart';
import '../features/grocery_subCtegory/usecases/get_category_products_usecase.dart';
import '../features/grocery_subCtegory/usecases/get_sub_categories_by_category_usecase.dart';
import '../features/grocery_subCtegory/usecases/homePage_usecase.dart';
import '../features/grocery_category/bloc/home_tabs_bloc.dart';
import '../features/grocery_category/domain/usecase/get_home_tabs_usecase.dart';
import '../features/grocery_category/bloc/home_sections/home_sections_bloc.dart';
import '../features/grocery_category/domain/usecase/get_home_sections_usecase.dart';
import '../features/profile/domain/usecase/support_usecases.dart';
import '../features/profile/bloc/support/support_categories_bloc.dart';
import '../features/profile/bloc/support/create_support_ticket_bloc.dart';
import '../features/profile/bloc/support/support_tickets_bloc.dart';
import '../features/profile/bloc/support/support_ticket_details_bloc.dart';
import '../features/profile/bloc/support/support_ticket_reply_bloc.dart';
import '../features/profile/bloc/support/support_ticket_reopen_bloc.dart';
import '../features/profile/bloc/support/support_ticket_close_bloc.dart';
import '../features/home/bloc/entity_category/entity_category_bloc.dart';
import '../features/home/bloc/grocery_category/grocery_category_bloc.dart';
import '../features/home/bloc/tag_products/tag_products_bloc.dart';
import '../features/home/bloc/sliders/sliders_bloc.dart';
import '../features/home/domain/usecase/get_entity_categories_usecase.dart';
import '../features/home/domain/usecase/get_grocery_categories_usecase.dart';
import '../features/home/domain/usecase/get_tag_products_usecase.dart';
import '../features/home/domain/usecase/get_sliders_usecase.dart';
import '../features/mainCetegories/bloc/mainCategories_bloc.dart';
import '../features/mainCetegories/domain/usecase/mainCategories_usecase.dart';
import '../features/orders/bloc/food_order_bloc.dart';
import '../features/orders/bloc/food_rating_bloc.dart';
import '../features/orders/bloc/order_bloc.dart';
import '../features/orders/bloc/order_rating_bloc.dart';
import '../features/orders/domain/usecase/food_order_usecases.dart';
import '../features/orders/domain/usecase/food_rating_usecases.dart';
import '../features/orders/domain/usecase/order_rating_usecase.dart';
import '../features/productDetails/bloc/product_details_bloc.dart';
import '../features/productDetails/domain/usecase/product_details_usecase.dart';
import '../features/profile/bloc/cms_page/cms_page_bloc.dart';
import '../features/profile/bloc/profile_blocs/profile_bloc.dart';
import '../features/profile/domain/usecase/get_cms_page_usecase.dart';
import '../features/profile/domain/usecase/profile_usecases.dart';
import '../features/restaurant_details/bloc/restaurant_details_bloc.dart';
import '../features/search/bloc/search_bloc.dart';
import '../features/search/domain/usecases/search_products_usecase.dart';
import '../features/wallet/bloc/wallet_bloc.dart';
import '../features/wishlist/bloc/wishlist_bloc.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  /// CORE
  getIt.registerLazySingleton<Dio>(() {
    final dio = Dio();
    dio.interceptors.add(ApiInterceptor(dio));
    return dio;
  });
  getIt.registerLazySingleton<AppRoutes>(() => AppRoutes());
  getIt.registerLazySingleton<ApiHelper>(() => ApiHelper(getIt<Dio>()));

  /// PAYMENT GATEWAYS
  getIt.registerLazySingleton<PhonePeService>(() => PhonePeService());
  getIt.registerLazySingleton<CashfreeService>(() => CashfreeService());
  getIt.registerLazySingleton<PaymentGatewayService>(
    () => PaymentGatewayService(
      phonePeService: getIt<PhonePeService>(),
      cashfreeService: getIt<CashfreeService>(),
    ),
  );
  getIt.registerLazySingleton<CashfreePaymentService>(
    () => CashfreePaymentService(),
  );
  getIt.registerLazySingleton<PhonePePaymentService>(
    () => PhonePePaymentService.instance,
  );
  getIt.registerLazySingleton<PaymentOrchestratorService>(
    () => PaymentOrchestratorService.instance,
  );
  getIt.registerLazySingleton<FirebaseAuthService>(() => FirebaseAuthService());

  /// SINGLE CENTRAL DATASOURCE
  getIt.registerLazySingleton<RemoteDataSource>(
    () => RemoteDataSourceImpl(getIt<ApiHelper>(), getIt<Dio>()),
  );

  /// SINGLE CENTRAL REPOSITORY
  getIt.registerLazySingleton<Repository>(
    () => AuthRepositoryImpl(getIt<RemoteDataSource>()),
  );

  /// USECASES & BLOCS
  // Auth
  getIt.registerLazySingleton(() => AuthInitiateUseCase(getIt<Repository>()));
  getIt.registerFactory(() => AuthInitiateBloc(getIt()));

  getIt.registerLazySingleton(() => AuthVerifyUseCase(getIt<Repository>()));
  getIt.registerFactory(() => AuthVerifyBloc(getIt()));

  getIt.registerLazySingleton(() => SendOtpUseCase(getIt<Repository>()));
  getIt.registerFactory(() => SendOtpBloc(getIt()));

  getIt.registerLazySingleton(() => VerifyOtpUseCase(getIt<Repository>()));
  getIt.registerFactory(() => VerifyOtpBloc(getIt()));

  getIt.registerLazySingleton(() => RegisterUseCase(getIt<Repository>()));
  getIt.registerFactory(() => RegisterBloc(getIt()));

  getIt.registerLazySingleton(() => RegiVerifyOtpUseCase(getIt<Repository>()));
  getIt.registerFactory(() => RegiVerifyOtpBloc(getIt()));

  getIt.registerLazySingleton(() => LogoutUseCase(getIt<Repository>()));
  getIt.registerFactory(() => LogoutBloc(getIt()));

  // Main Categories
  getIt.registerLazySingleton(() => MainCategoriesUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => MainCategoriesBloc(getIt()));

  // Home Page
  getIt.registerLazySingleton(() => HomePageUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => HomePageBloc(getIt()));
  getIt.registerLazySingleton(() => GetTagProductsUseCase(getIt<Repository>()));
  getIt.registerFactory(() => HomeTagProductsBloc(getIt()));
  getIt.registerLazySingleton(() => GetSlidersUseCase(getIt<Repository>()));
  getIt.registerFactory(() => SlidersBloc(getIt()));

  // Home Tabs
  getIt.registerLazySingleton(() => GetHomeTabsUseCase(getIt<Repository>()));
  getIt.registerFactory(() => HomeTabsBloc(getIt()));

  // Home Sections
  getIt.registerLazySingleton(
    () => GetHomeSectionsUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(() => HomeSectionsBloc(getIt()));

  // Category Products
  getIt.registerLazySingleton(
    () => GetCategoryProductsUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GetCategoryFiltersUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GetSubCategoriesByCategoryUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => CategoryProductsBloc(
      getCategoryProductsUseCase: getIt(),
      getCategoryFiltersUseCase: getIt(),
      getSubCategoriesByCategoryUseCase: getIt(),
    ),
  );

  // Search Products
  getIt.registerLazySingleton(() => SearchProductsUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => SearchBloc(searchProductsUseCase: getIt()));

  // Entity Categories
  getIt.registerLazySingleton(
    () => GetEntityCategoriesUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => EntityCategoryBloc(getEntityCategoriesUseCase: getIt()),
  );

  // Grocery Categories
  getIt.registerLazySingleton(
    () => GetGroceryCategoriesUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GroceryCategoryBloc(getGroceryCategoriesUseCase: getIt()),
  );

  // Vendor Banners
  getIt.registerLazySingleton(
    () => GetVendorBannersUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => VendorBannerBloc(getVendorBannersUseCase: getIt()),
  );

  // Vendor Entity Category
  getIt.registerLazySingleton(
    () => GetVendorEntityCategoriesUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GetVendorEntityCategoryFiltersUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => VendorEntityCategoryBloc(
      getVendorEntityCategoriesUseCase: getIt(),
      getVendorEntityCategoryFiltersUseCase: getIt(),
    ),
  );

  // Vendor Home Section
  getIt.registerLazySingleton(
    () => GetVendorHomeSectionsUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GetVendorHomeSectionFiltersUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => VendorHomeSectionBloc(
      getVendorHomeSectionsUseCase: getIt(),
      getVendorHomeSectionFiltersUseCase: getIt(),
    ),
  );

  // Web Vendor Search
  getIt.registerLazySingleton<SearchWebVendorsUseCase>(
    () => SearchWebVendorsUseCase(getIt<Repository>()),
  );

  // Food Item & Restaurant Search
  getIt.registerLazySingleton<SearchFoodUseCase>(
    () => SearchFoodUseCase(getIt<Repository>()),
  );
  getIt.registerFactory<FoodSearchBloc>(
    () => FoodSearchBloc(searchFoodUseCase: getIt<SearchFoodUseCase>()),
  );
  getIt.registerFactory<FoodItemSearchBloc>(
    () => FoodItemSearchBloc(searchFoodUseCase: getIt<SearchFoodUseCase>()),
  );

  // Restaurant Details
  getIt.registerFactory(
    () => RestaurantDetailsBloc(repository: getIt<Repository>()),
  );

  // Product Details
  getIt.registerLazySingleton(() => ProductDetailsUseCase(getIt<Repository>()));
  getIt.registerFactory(() => ProductDetailsBloc(getIt()));

  // Address
  getIt.registerLazySingleton(() => GetAddressListUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => AddAddressUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => UpdateAddressUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => DeleteAddressUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(
    () => AddressBloc(
      getAddressListUseCase: getIt(),
      addAddressUseCase: getIt(),
      updateAddressUseCase: getIt(),
      deleteAddressUseCase: getIt(),
    ),
  );

  // Places
  getIt.registerLazySingleton(() => SearchPlacesUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(
    () => GetPlaceDetailsUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => PlacesBloc(
      searchPlacesUseCase: getIt(),
      getPlaceDetailsUseCase: getIt(),
    ),
  );

  // Cart
  getIt.registerLazySingleton(() => AddToCartUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => GetCartListUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => UpdateCartUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => ClearCartUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(
    () => ValidateAddressUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(() => RemoveCartItemUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(
    () => GetAvailableCouponsUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(() => ApplyCouponUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => RemoveCouponUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => ValidateCouponUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(
    () => CalculateFoodOrderTotalsUseCase(getIt<Repository>()),
  );

  getIt.registerLazySingleton(
    () => CartBloc(
      addToCartUseCase: getIt(),
      getCartListUseCase: getIt(),
      updateCartUseCase: getIt(),
      clearCartUseCase: getIt(),
      validateAddressUseCase: getIt(),
      removeCartItemUseCase: getIt(),
      getAvailableCouponsUseCase: getIt(),
      applyCouponUseCase: getIt(),
      removeCouponUseCase: getIt(),
      validateCouponUseCase: getIt(),
      calculateFoodOrderTotalsUseCase: getIt(),
    ),
  );

  getIt.registerLazySingleton(
    () => FoodCartBloc(
      addToCartUseCase: getIt(),
      getCartListUseCase: getIt(),
      updateCartUseCase: getIt(),
      clearCartUseCase: getIt(),
      validateAddressUseCase: getIt(),
      removeCartItemUseCase: getIt(),
      getAvailableCouponsUseCase: getIt(),
      applyCouponUseCase: getIt(),
      removeCouponUseCase: getIt(),
      validateCouponUseCase: getIt(),
      calculateFoodOrderTotalsUseCase: getIt(),
    ),
  );

  // Checkout
  getIt.registerFactory(() => CheckoutBloc(repository: getIt<Repository>()));

  // Grocery Orders
  getIt.registerFactory(
    () => GroceryOrderBloc(repository: getIt<Repository>()),
  );

  // Food Orders
  getIt.registerLazySingleton(
    () => GetFoodOrdersListUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GetFoodOrderDetailsUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(() => PlaceFoodOrderUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(
    () => CancelFoodOrderUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => GetAvailableFoodCouponsUseCase(getIt<Repository>()),
  );

  getIt.registerFactory(
    () => FoodOrderBloc(
      getOrdersListUseCase: getIt(),
      getOrderDetailsUseCase: getIt(),
      placeOrderUseCase: getIt(),
      cancelOrderUseCase: getIt(),
    ),
  );

  // Food Rating
  getIt.registerLazySingleton(
    () => SubmitFoodVendorRatingUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => SubmitFoodItemRatingsUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => SubmitFoodDeliveryRatingUseCase(getIt<Repository>()),
  );
  getIt.registerLazySingleton(
    () => FetchFoodOrderRatingsUseCase(getIt<Repository>()),
  );

  getIt.registerFactory(
    () => FoodRatingBloc(
      submitVendorRatingUseCase: getIt(),
      submitItemRatingsUseCase: getIt(),
      submitDeliveryRatingUseCase: getIt(),
      fetchOrderRatingsUseCase: getIt(),
    ),
  );

  // Order Rating
  getIt.registerLazySingleton(
    () => SubmitOrderRatingUseCase(getIt<Repository>()),
  );

  getIt.registerFactory(
    () => OrderRatingBloc(submitOrderRatingUseCase: getIt()),
  );

  // Wishlist
  getIt.registerLazySingleton(
    () => WishlistBloc(repository: getIt<Repository>()),
  );

  // Profile
  getIt.registerLazySingleton(() => GetProfileUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => UpdateProfileUseCase(getIt<Repository>()));
  getIt.registerLazySingleton(() => DeleteAccountUseCase(getIt<Repository>()));

  getIt.registerFactory(
    () => ProfileBloc(
      getProfileUseCase: getIt(),
      updateProfileUseCase: getIt(),
      deleteAccountUseCase: getIt(),
    ),
  );

  // CMS
  getIt.registerLazySingleton(() => GetCmsPageUseCase(getIt<Repository>()));
  getIt.registerFactory(() => CmsPageBloc(getCmsPageUseCase: getIt()));

  // Support
  getIt.registerLazySingleton(
    () => GetSupportCategoriesUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => SupportCategoriesBloc(getSupportCategoriesUseCase: getIt()),
  );
  getIt.registerLazySingleton(
    () => CreateSupportTicketUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => CreateSupportTicketBloc(createSupportTicketUseCase: getIt()),
  );
  getIt.registerLazySingleton(
    () => GetSupportTicketsUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => SupportTicketsBloc(getSupportTicketsUseCase: getIt()),
  );
  getIt.registerLazySingleton(
    () => GetSupportTicketDetailsUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => SupportTicketDetailsBloc(getSupportTicketDetailsUseCase: getIt()),
  );
  getIt.registerLazySingleton(
    () => ReplyToSupportTicketUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => SupportTicketReplyBloc(replyToSupportTicketUseCase: getIt()),
  );
  getIt.registerLazySingleton(
    () => ReopenSupportTicketUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => SupportTicketReopenBloc(reopenSupportTicketUseCase: getIt()),
  );
  getIt.registerLazySingleton(
    () => CloseSupportTicketUseCase(getIt<Repository>()),
  );
  getIt.registerFactory(
    () => SupportTicketCloseBloc(closeSupportTicketUseCase: getIt()),
  );

  // Connectivity
  getIt.registerLazySingleton<ConnectivityBloc>(() => ConnectivityBloc());

  // Wallet
  getIt.registerLazySingleton(
    () => WalletBloc(repository: getIt<Repository>()),
  );
}

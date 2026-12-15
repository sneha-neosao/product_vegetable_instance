import 'dart:convert';

import 'package:fpdart/fpdart.dart';

import '../../core/api/api/api_exception.dart';
import '../../core/errors/failures.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/usecase/usecase.dart';
import '../../features/home/domain/usecase/get_entity_categories_usecase.dart';
import '../datasource/auth_remote_datasource.dart';

import '../models/address_model/address_model.dart';
import '../models/address_model/places_model.dart';
import '../models/auth_model/auth_initiate_model.dart';
import '../models/auth_model/auth_verify_model.dart';
import '../models/auth_model/regiVerifyOtp_model.dart';
import '../models/auth_model/register_model.dart';
import '../models/auth_model/sendOtp_model.dart';
import '../models/auth_model/verifyOtp_model.dart';
import '../models/auth_model/logout_model.dart';
import '../models/cart_model/cart_model.dart';
import '../models/cart_model/coupon_model.dart';
import '../models/checkout_model/checkout_model.dart';
import '../models/vendor_model/vendor_banner_model.dart';
import '../models/vendor_model/vendor_entity_category_model.dart';
import '../models/vendor_model/vendor_home_section_model.dart';
import '../models/vendor_model/web_vendor_search_response_model.dart';
import '../models/vendor_model/food_search_response_model.dart';
import '../../features/food_category/data/domain/usecase/search_food_usecase.dart';
import '../models/category_model/category_filters_model.dart';
import '../models/category_model/homePage_model.dart';
import '../models/category_model/entity_category_model.dart';
import '../models/category_model/grocery_category_model.dart';
import '../models/category_model/homeTab_model.dart';
import '../models/category_model/home_sections_response.dart';
import '../models/category_model/mainCategory_model.dart';
import '../models/category_model/slider_model.dart';
import '../models/category_model/tag_products_model.dart';
import '../models/order_model/food_order_model.dart';
import '../models/order_model/food_rating_model.dart';
import '../models/order_model/order_model.dart';
import '../models/order_model/order_rating_model.dart';
import '../models/product_model/product_details_model.dart';
import '../models/cms_model/cms_page_model.dart';
import '../models/support_model/support_category_model.dart';
import '../models/support_model/support_ticket_details_model.dart';
import '../models/support_model/support_ticket_model.dart';
import '../models/profile_model/profile_model.dart';
import '../models/profile_model/rating_model.dart';
import '../models/vendor_model/vendor_details_model.dart';
import '../models/vendor_model/vendor_item_details_model.dart';
import '../models/vendor_model/vendor_list_model.dart';
import '../models/product_model/grocery_search_response_model.dart';
import '../models/wallet_model/wallet_model.dart';
import '../models/wishlist_model/wishlist_model.dart';

import '../../features/address/domain/usecase/address_usecases.dart';
import '../../features/address/domain/usecase/places_usecases.dart';
import '../../features/auth/domain/usecase/auth_initiate_usecase.dart';
import '../../features/auth/domain/usecase/auth_verify_usecase.dart';
import '../../features/auth/domain/usecase/regiVerifyOtp_usecase.dart';
import '../../features/auth/domain/usecase/register_usecase.dart';
import '../../features/auth/domain/usecase/sendOtp_usecase.dart';
import '../../features/auth/domain/usecase/verifyOtp_usecase.dart';
import '../../features/cart/data/cart_data.dart' as cd;
import '../../features/cart/domain/usecase/cart_usecases.dart';
import '../../features/checkout/domain/usecase/checkout_usecases.dart';
import '../../features/food_category/data/domain/usecase/get_vendor_banners_usecase.dart';
import '../../features/food_category/data/domain/usecase/get_vendor_entity_categories_usecase.dart';
import '../../features/food_category/data/domain/usecase/get_vendor_home_sections_usecase.dart';
import '../../features/food_category/data/domain/usecase/search_web_vendors_usecase.dart';
import '../../features/grocery_subCtegory/usecases/get_category_filters_usecase.dart';
import '../../features/grocery_subCtegory/usecases/get_category_products_usecase.dart';
import '../../features/grocery_subCtegory/usecases/homePage_usecase.dart';
import '../../features/home/domain/usecase/get_tag_products_usecase.dart';
import '../../features/home/domain/usecase/get_sliders_usecase.dart';
import '../../features/home/domain/usecase/get_grocery_categories_usecase.dart';
import '../../features/mainCetegories/domain/usecase/mainCategories_usecase.dart';
import '../../features/orders/domain/usecase/food_order_usecases.dart';
import '../../features/orders/domain/usecase/food_rating_usecases.dart';
import '../../features/orders/domain/usecase/grocery_order_usecases.dart';
import '../../features/orders/domain/usecase/order_rating_usecase.dart';
import '../../features/productDetails/domain/usecase/product_details_usecase.dart';
import '../../features/profile/domain/usecase/get_cms_page_usecase.dart';
import '../../features/profile/domain/usecase/profile_usecases.dart';
import '../../features/restaurant_details/domain/usecase/restaurant_details_usecases.dart';
import '../../features/search/domain/usecases/search_products_usecase.dart';
import '../../features/wallet/domain/usecase/wallet_usecases.dart';
import '../../features/wishlist/domain/usecase/wishlist_usecases.dart';

abstract class Repository {
  // --- Auth ---
  Future<Either<Failure, AuthInitiateModel>> initiateAuth(
    AuthInitiateParams params,
  );
  Future<Either<Failure, AuthVerifyModel>> verifyAuth(AuthVerifyParams params);
  Future<Either<Failure, SendOtpModel>> sendOtp(SendOtpParams params);
  Future<Either<Failure, VerifyOtpModel>> verifyOtp(VerifyOtpParams params);
  Future<Either<Failure, RegisterModel>> register(RegisterParams params);
  Future<Either<Failure, RegiVerifyOtpModel>> regiVerifyOtp(
    RegiVerifyOtpParams params,
  );
  Future<Either<Failure, LogoutModel>> logout();

  // --- Main Categories ---
  Future<Either<Failure, MainCategoryModel>> getMainCategories(
    MainCategoriesParams params,
  );

  // --- Home & Grocery Categories ---
  Future<Either<Failure, EntityCategoryResponse>> fetchEntityCategories(
    GetEntityCategoriesParams params,
  );
  Future<Either<Failure, GroceryCategoryResponse>> fetchGroceryCategories(
    GetGroceryCategoriesParams params,
  );

  // --- Grocery SubCategory / HomePage / Products ---
  Future<Either<Failure, HomeTabsResponse>> fetchHomeTabs({
    required String mainCategorySlug,
    int page = 1,
    int limit = 10,
  });
  Future<Either<Failure, HomeSectionsResponse>> fetchHomeSections({
    required String homeTabSlug,
    int page = 1,
    int limit = 10,
    bool includeEmpty = false,
    double? lat,
    double? lng,
    double? latitude,
    double? longitude,
  });
  Future<Either<Failure, HomePageModel>> fetchHomePageData(
    HomePageParams params,
  );
  Future<Either<Failure, SliderListResponse>> fetchSliders(
    GetSlidersParams params,
  );
  Future<Either<Failure, HomeTagProductsResponse>> fetchTagProducts(
    GetTagProductsParams params,
  );
  Future<Either<Failure, CategoryProductsResponse>> fetchCategoryProducts(
    GetCategoryProductsParams params,
  );
  Future<Either<Failure, CategoryFiltersResponse>> fetchCategoryFilters(
    GetCategoryFiltersParams params,
  );
  Future<Either<Failure, List<SubCategoryModel>>> fetchSubCategoriesByCategory(
    String categorySlug,
  );

  // --- Food Category / Vendors ---
  Future<Either<Failure, VendorBannerListResponse>> fetchVendorBanners(
    GetVendorBannersParams params,
  );
  Future<Either<Failure, VendorEntityCategoryResponse>>
  fetchVendorEntityCategories(GetVendorEntityCategoriesParams params);
  Future<Either<Failure, VendorEntityCategoryFilterResponse>>
  fetchVendorEntityCategoryFilters(NoParams params);
  Future<Either<Failure, VendorHomeSectionResponse>> fetchVendorHomeSections(
    GetVendorHomeSectionsParams params,
  );
  Future<Either<Failure, VendorHomeSectionFiltersResponse>>
  fetchVendorHomeSectionFilters(NoParams params);
  Future<Either<Failure, WebVendorSearchResponse>> searchWebVendors(
    SearchWebVendorsParams params,
  );
  Future<Either<Failure, FoodSearchResponseModel>> searchFoodAndRestaurants(
    FoodSearchParams params,
  );

  // --- Restaurant Details ---
  Future<Either<Failure, VendorListResponse>> getVendorList(
    GetVendorListParams params,
  );
  Future<Either<Failure, VendorDetailsResponse>> getVendorDetails(
    GetVendorDetailsParams params,
  );
  Future<Either<Failure, VendorItemDetailsResponse>> getVendorItemDetails(
    GetVendorItemDetailsParams params,
  );
  Future<Either<Failure, VendorFiltersResponse>> getVendorFilters(
    GetVendorFiltersParams params,
  );

  // --- Product Details ---
  Future<ProductDetailsModel> getProductDetails(ProductDetailsParams params);

  // --- Address & Places ---
  Future<Either<Failure, AddressListResponse>> getAddressList(NoParams params);
  Future<Either<Failure, AddressModel>> addAddress(AddAddressParams params);
  Future<Either<Failure, AddressModel>> updateAddress(
    UpdateAddressParams params,
  );
  Future<Either<Failure, String>> deleteAddress(DeleteAddressParams params);
  Future<Either<Failure, List<PlacesSuggestion>>> searchPlaces(
    SearchPlacesParams params,
  );
  Future<Either<Failure, PlaceDetails>> getPlaceDetails(
    GetPlaceDetailsParams params,
  );

  // --- Cart ---
  Future<CartResponse> addToCart(AddToCartParams params);
  Future<CartResponse> getCartList(GetCartListParams params);
  Future<CartResponse> updateCart(UpdateCartParams params);
  Future<CartResponse> clearCart(ClearCartParams params);
  Future<CartResponse> validateAddress(ValidateAddressParams params);
  Future<CartResponse> removeCartItem(RemoveCartItemParams params);
  Future<CouponListResponse> getAvailableCoupons(
    GetAvailableCouponsParams params,
  );
  Future<ApplyCouponResponse> applyCoupon(ApplyCouponParams params);
  Future<ApplyCouponResponse> removeCoupon(RemoveCouponParams params);
  Future<ValidateCouponResponse> validateCoupon(ValidateCouponParams params);

  // --- Checkout ---
  Future<Either<Failure, List<SlotModel>>> getAvailableSlots(NoParams params);
  Future<Either<Failure, OrderSettingsModel>> getOrderSettings(NoParams params);
  Future<Either<Failure, PlaceOrderResponseModel>> placeOrder(
    PlaceOrderParams params,
  );

  // --- Grocery Orders & Ratings ---
  Future<Either<Failure, OrderListResponse>> getOrdersList(NoParams params);
  Future<Either<Failure, OrderDetailsModel>> getOrderDetails(
    GetOrderDetailsParams params,
  );
  Future<Either<Failure, CancelOrderResponseModel>> cancelOrder(
    CancelOrderParams params,
  );
  Future<Either<Failure, void>> submitProductRatings(
    SubmitProductRatingsParams params,
  );
  Future<Either<Failure, void>> submitDeliveryRating(
    SubmitDeliveryRatingParams params,
  );
  Future<Either<Failure, OrderRatingsResponseModel>> fetchOrderRatings(
    FetchOrderRatingsParams params,
  );
  Future<Either<Failure, OrderRatingResponseModel>> submitOrderRating(
    SubmitOrderRatingParams params,
  );

  // --- Food Orders & Ratings ---
  Future<Either<Failure, FoodOrderListResponse>> getFoodOrdersList(
    NoParams params,
  );
  Future<Either<Failure, FoodOrderDetailsModel>> getFoodOrderDetails(
    GetFoodOrderDetailsParams params,
  );
  Future<Either<Failure, FoodOrderDetailsModel>> placeFoodOrder(
    PlaceFoodOrderParams params,
  );
  Future<Either<Failure, FoodCalculateTotalsResponseModel>>
  calculateFoodOrderTotals(CalculateFoodOrderTotalsParams params);
  Future<Either<Failure, FoodCancelOrderResponseModel>> cancelFoodOrder(
    CancelFoodOrderParams params,
  );
  Future<Either<Failure, List<dynamic>>> getAvailableFoodCoupons(
    GetAvailableFoodCouponsParams params,
  );
  Future<Either<Failure, void>> submitFoodVendorRating(
    SubmitFoodVendorRatingParams params,
  );
  Future<Either<Failure, void>> submitFoodItemRatings(
    SubmitFoodItemRatingsParams params,
  );
  Future<Either<Failure, void>> submitFoodDeliveryRating(
    SubmitFoodDeliveryRatingParams params,
  );
  Future<Either<Failure, FoodOrderRatingsResponseModel>> fetchFoodOrderRatings(
    FetchFoodOrderRatingsParams params,
  );

  // --- Search ---
  Future<Either<Failure, GrocerySearchResponse>> searchProducts(
    SearchProductsParams params,
  );

  // --- Profile & CMS ---
  Future<Either<Failure, ProfileResponseModel>> getProfile(NoParams params);
  Future<Either<Failure, ProfileModel>> updateProfile(
    UpdateProfileParams params,
  );
  Future<Either<Failure, String>> deleteAccount(NoParams params);
  Future<Either<Failure, CmsPageResponse>> fetchCmsPage(
    GetCmsPageParams params,
  );

  // --- Support ---
  Future<Either<Failure, List<SupportCategoryModel>>> getSupportCategories(
    bool isOrderRelated,
  );
  Future<Either<Failure, CreateSupportTicketResponse>> createSupportTicket(
    CreateSupportTicketParams params,
  );
  Future<Either<Failure, SupportTicketsListResponseModel>> getSupportTickets(
    GetSupportTicketsParams params,
  );
  Future<Either<Failure, SupportTicketDetailsResponseModel>>
  getSupportTicketDetails(String ticketNumber);
  Future<Either<Failure, SupportTicketReplyResponseModel>> replyToSupportTicket(
    SupportTicketReplyParams params,
  );
  Future<Either<Failure, SupportTicketReopenResponseModel>> reopenSupportTicket(
    SupportTicketReopenParams params,
  );
  Future<Either<Failure, SupportTicketCloseResponseModel>> closeSupportTicket(
    SupportTicketCloseParams params,
  );

  // --- Wallet ---
  Future<WalletSummary> getWalletSummary();
  Future<WalletTransactionsResponse> getWalletTransactions(
    GetWalletTransactionsParams params,
  );
  Future<WalletApplyResponse> applyWallet(ApplyWalletParams params);
  Future<WalletRemoveResponse> removeWallet();

  // --- Wishlist ---
  Future<Either<Failure, WishlistToggleResponse>> toggleWishlist(
    ToggleWishlistParams params,
  );
  Future<Either<Failure, List<WishlistItemModel>>> getWishlist(NoParams params);
}

class AuthRepositoryImpl implements Repository {
  final RemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.remoteDataSource);

  String _extractErrorMessage(dynamic e) {
    if (e is ApiException && e.message.isNotEmpty) return e.message;
    final str = e.toString();
    return str.startsWith('Exception: ')
        ? str.substring('Exception: '.length)
        : str;
  }

  // --- Auth ---
  @override
  Future<Either<Failure, AuthInitiateModel>> initiateAuth(
    AuthInitiateParams params,
  ) async {
    try {
      final result = await remoteDataSource.initiateAuth(params);
      if (result.status == null ||
          result.status == 200 ||
          result.status == 201) {
        return Right(result);
      }
      return Left(
        ServerFailure(result.message ?? 'Failed to initiate authentication'),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, AuthVerifyModel>> verifyAuth(
    AuthVerifyParams params,
  ) async {
    try {
      final result = await remoteDataSource.verifyAuth(params);
      if (result.status == null ||
          result.status == 200 ||
          result.status == 201) {
        return Right(result);
      }
      return Left(
        ServerFailure(result.message ?? 'Failed to verify authentication'),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SendOtpModel>> sendOtp(SendOtpParams params) async {
    try {
      final result = await remoteDataSource.sendOtp(params);
      if (result.status == 200 || result.status == 201) {
        return Right(result);
      }
      return Left(ServerFailure(result.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VerifyOtpModel>> verifyOtp(
    VerifyOtpParams params,
  ) async {
    try {
      final res = await remoteDataSource.verifyOtp(params);
      if (res.status == 200 || res.status == 201) {
        if (res.data != null && res.data!.isExist != false) {
          if (res.data!.accessToken != null &&
              res.data!.accessToken!.isNotEmpty) {
            await SecureStorage.saveAccessToken(res.data!.accessToken!);
          }
          if (res.data!.refreshToken != null &&
              res.data!.refreshToken!.isNotEmpty) {
            await SecureStorage.saveRefreshToken(res.data!.refreshToken!);
          }
          if (res.data!.customer != null) {
            await SecureStorage.saveCustomerId(res.data!.customer!.id);
            await SecureStorage.saveCustomerName(res.data!.customer!.name);
            await SecureStorage.saveCustomerContact(
              res.data!.customer!.contact,
            );
            await SecureStorage.saveCustomerEmail(res.data!.customer!.email);
            await SecureStorage.saveCustomerUuid(res.data!.customer!.uuId);
          }
        }
        return Right(res);
      }
      return Left(ServerFailure(res.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, RegisterModel>> register(RegisterParams params) async {
    try {
      final result = await remoteDataSource.register(params);
      if (result.status == 200 || result.status == 201) {
        if (result.data != null) {
          if (result.data!.accessToken.isNotEmpty) {
            await SecureStorage.saveAccessToken(result.data!.accessToken);
          }
          if (result.data!.refreshToken.isNotEmpty) {
            await SecureStorage.saveRefreshToken(result.data!.refreshToken);
          }
          if (result.data!.customer != null) {
            await SecureStorage.saveCustomerId(result.data!.customer!.id);
            await SecureStorage.saveCustomerName(result.data!.customer!.name);
            await SecureStorage.saveCustomerContact(
              result.data!.customer!.contact,
            );
            await SecureStorage.saveCustomerEmail(result.data!.customer!.email);
            await SecureStorage.saveCustomerUuid(result.data!.customer!.uuId);
          }
        }
        return Right(result);
      }
      return Left(ServerFailure(result.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, RegiVerifyOtpModel>> regiVerifyOtp(
    RegiVerifyOtpParams params,
  ) async {
    try {
      final result = await remoteDataSource.regiVerifyOtp(params);
      if (result.status == 200 || result.status == 201) {
        if (result.data != null) {
          await SecureStorage.saveAccessToken(result.data!.accessToken);
          await SecureStorage.saveRefreshToken(result.data!.refreshToken);
          await SecureStorage.saveCustomerId(result.data!.customer.id);
          await SecureStorage.saveCustomerName(result.data!.customer.name);
          await SecureStorage.saveCustomerContact(
            result.data!.customer.contact,
          );
          await SecureStorage.saveCustomerEmail(result.data!.customer.email);
          await SecureStorage.saveCustomerUuid(result.data!.customer.uuId);
        }
        return Right(result);
      }
      return Left(ServerFailure(result.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, LogoutModel>> logout() async {
    try {
      final result = await remoteDataSource.logout();
      if (result.status == 200 || result.status == 201) {
        await SecureStorage.clearAll();
        return Right(result);
      }
      return Left(ServerFailure(result.message));
    } catch (e) {
      final msg = _extractErrorMessage(e);

      return Left(ServerFailure(msg));
    }
  }

  // --- Main Categories ---
  @override
  Future<Either<Failure, MainCategoryModel>> getMainCategories(
    MainCategoriesParams params,
  ) async {
    try {
      final result = await remoteDataSource.getMainCategories(params);
      if (result.status == 200 || result.status == 201) return Right(result);
      return Left(ServerFailure(result.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Home & Grocery Categories ---
  @override
  Future<Either<Failure, EntityCategoryResponse>> fetchEntityCategories(
    GetEntityCategoriesParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchEntityCategories(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch entity categories"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, GroceryCategoryResponse>> fetchGroceryCategories(
    GetGroceryCategoriesParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchGroceryCategories(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch grocery categories"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Grocery SubCategory / HomePage / Products ---
  @override
  Future<Either<Failure, HomeTabsResponse>> fetchHomeTabs({
    required String mainCategorySlug,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final data = await remoteDataSource.fetchHomeTabs(
        mainCategorySlug: mainCategorySlug,
        page: page,
        limit: limit,
      );
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(ServerFailure(data.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, HomeSectionsResponse>> fetchHomeSections({
    required String homeTabSlug,
    int page = 1,
    int limit = 10,
    bool includeEmpty = false,
    double? lat,
    double? lng,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final data = await remoteDataSource.fetchHomeSections(
        homeTabSlug: homeTabSlug,
        page: page,
        limit: limit,
        includeEmpty: includeEmpty,
        lat: lat,
        lng: lng,
        latitude: latitude,
        longitude: longitude,
      );
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(ServerFailure(data.message));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, HomePageModel>> fetchHomePageData(
    HomePageParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchHomePageData(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch home page data"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SliderListResponse>> fetchSliders(
    GetSlidersParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchSliders(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(ServerFailure(data.message ?? 'Failed to fetch sliders'));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, HomeTagProductsResponse>> fetchTagProducts(
    GetTagProductsParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchTagProducts(params);
      if (data.status == 200) return Right(data);
      if (data.status == 300) return Right(data);
      return Left(
        ServerFailure(
          data.message.isNotEmpty
              ? data.message
              : "Failed to fetch tag-wise home products",
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, CategoryProductsResponse>> fetchCategoryProducts(
    GetCategoryProductsParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchCategoryProducts(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch category products"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, CategoryFiltersResponse>> fetchCategoryFilters(
    GetCategoryFiltersParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchCategoryFilters(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch category filters"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, List<SubCategoryModel>>> fetchSubCategoriesByCategory(
    String categorySlug,
  ) async {
    try {
      final data = await remoteDataSource.fetchSubCategoriesByCategory(
        categorySlug,
      );
      return Right(data);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Food Category / Vendors ---
  @override
  Future<Either<Failure, VendorBannerListResponse>> fetchVendorBanners(
    GetVendorBannersParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchVendorBanners(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch vendor banners"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorEntityCategoryResponse>>
  fetchVendorEntityCategories(GetVendorEntityCategoriesParams params) async {
    try {
      final data = await remoteDataSource.fetchVendorEntityCategories(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(
          data.message ?? "Failed to fetch vendor entity categories",
        ),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorEntityCategoryFilterResponse>>
  fetchVendorEntityCategoryFilters(NoParams params) async {
    try {
      final data = await remoteDataSource.fetchVendorEntityCategoryFilters(
        params,
      );
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(ServerFailure(data.message ?? "Failed to fetch filters"));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorHomeSectionResponse>> fetchVendorHomeSections(
    GetVendorHomeSectionsParams params,
  ) async {
    try {
      final response = await remoteDataSource.fetchVendorHomeSections(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(
        ServerFailure(response.message ?? "Failed to fetch home sections"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorHomeSectionFiltersResponse>>
  fetchVendorHomeSectionFilters(NoParams params) async {
    try {
      final response = await remoteDataSource.fetchVendorHomeSectionFilters(
        params,
      );
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(ServerFailure(response.message ?? "Failed to fetch filters"));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, WebVendorSearchResponse>> searchWebVendors(
    SearchWebVendorsParams params,
  ) async {
    try {
      final response = await remoteDataSource.searchWebVendors(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(
        ServerFailure(response.message ?? "Failed to fetch web vendors"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, FoodSearchResponseModel>> searchFoodAndRestaurants(
    FoodSearchParams params,
  ) async {
    try {
      final response = await remoteDataSource.searchFoodAndRestaurants(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(
        ServerFailure(response.message ?? "Failed to fetch search results"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Restaurant Details ---
  @override
  Future<Either<Failure, VendorListResponse>> getVendorList(
    GetVendorListParams params,
  ) async {
    try {
      final response = await remoteDataSource.fetchVendorList(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(
        ServerFailure(response.message ?? "Failed to fetch vendor list"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorDetailsResponse>> getVendorDetails(
    GetVendorDetailsParams params,
  ) async {
    try {
      final response = await remoteDataSource.fetchVendorDetails(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(
        ServerFailure(response.message ?? "Failed to fetch vendor details"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorItemDetailsResponse>> getVendorItemDetails(
    GetVendorItemDetailsParams params,
  ) async {
    try {
      final response = await remoteDataSource.fetchVendorItemDetails(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(
        ServerFailure(response.message ?? "Failed to fetch item details"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, VendorFiltersResponse>> getVendorFilters(
    GetVendorFiltersParams params,
  ) async {
    try {
      final response = await remoteDataSource.fetchVendorFilters(params);
      if (response.status == 200 || response.status == 201)
        return Right(response);
      return Left(ServerFailure(response.message ?? "Failed to fetch filters"));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Product Details ---
  @override
  Future<ProductDetailsModel> getProductDetails(
    ProductDetailsParams params,
  ) async {
    return await remoteDataSource.fetchProductDetails(params);
  }

  // --- Address & Places ---
  @override
  Future<Either<Failure, AddressListResponse>> getAddressList(
    NoParams params,
  ) async {
    try {
      final result = await remoteDataSource.getAddressList(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, AddressModel>> addAddress(
    AddAddressParams params,
  ) async {
    try {
      final result = await remoteDataSource.addAddress(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, AddressModel>> updateAddress(
    UpdateAddressParams params,
  ) async {
    try {
      final result = await remoteDataSource.updateAddress(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, String>> deleteAddress(
    DeleteAddressParams params,
  ) async {
    try {
      final result = await remoteDataSource.deleteAddress(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, List<PlacesSuggestion>>> searchPlaces(
    SearchPlacesParams params,
  ) async {
    try {
      final result = await remoteDataSource.searchPlaces(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, PlaceDetails>> getPlaceDetails(
    GetPlaceDetailsParams params,
  ) async {
    try {
      final result = await remoteDataSource.getPlaceDetails(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Cart ---
  @override
  Future<CartResponse> addToCart(AddToCartParams params) async {
    cd.isFoodCart = params.isFood;
    final response = await remoteDataSource.addToCart(params);
    final cartResponse = CartResponse.fromJson(response);
    if (cartResponse.status == 200 && cartResponse.data != null) {
      await SecureStorage.saveCartData(
        jsonEncode(cartResponse.toJson()),
        isFood: params.isFood,
      );
    }
    return cartResponse;
  }

  @override
  Future<CartResponse> getCartList(GetCartListParams params) async {
    try {
      final response = await remoteDataSource.getCartList(params);
      final cartResponse = CartResponse.fromJson(response);
      if (cartResponse.status == 200 && cartResponse.data != null) {
        final itemCount = cartResponse.data!.items?.length ?? 0;
        if (itemCount > 0) {
          final firstItem = cartResponse.data!.items!.first;
          final isActualFood =
              firstItem.vendorItem != null ||
              (firstItem.cuisineType != null &&
                  firstItem.cuisineType!.isNotEmpty) ||
              (firstItem.foodType != null && firstItem.foodType!.isNotEmpty) ||
              firstItem.addonData.isNotEmpty ||
              (firstItem.vendorItemId != null &&
                  firstItem.productVariantId == 0);

          if (isActualFood) {
            cd.isFoodCart = true;
            await SecureStorage.saveCartData(
              jsonEncode(cartResponse.toJson()),
              isFood: true,
            );
            await SecureStorage.deleteCartData(isFood: false);
          } else {
            cd.isFoodCart = false;
            await SecureStorage.saveCartData(
              jsonEncode(cartResponse.toJson()),
              isFood: false,
            );
            await SecureStorage.deleteCartData(isFood: true);
          }
        } else {
          await SecureStorage.deleteCartData(isFood: params.isFood);
        }
      }
      return cartResponse;
    } catch (e) {
      if (e is NotFoundException) {
        await SecureStorage.deleteCartData(isFood: params.isFood);
        return CartResponse(
          status: 200,
          message: 'Cart is empty',
          data: CartData(items: [], totalItems: 0),
        );
      }
      final localData = await SecureStorage.getCartData(isFood: params.isFood);
      if (localData != null && localData.isNotEmpty) {
        return CartResponse.fromJson(jsonDecode(localData));
      }
      rethrow;
    }
  }

  @override
  Future<CartResponse> updateCart(UpdateCartParams params) async {
    cd.isFoodCart = params.isFood;
    final response = await remoteDataSource.updateCart(params);
    final cartResponse = CartResponse.fromJson(response);
    if (cartResponse.status == 200 && cartResponse.data != null) {
      await SecureStorage.saveCartData(
        jsonEncode(cartResponse.toJson()),
        isFood: params.isFood,
      );
    }
    return cartResponse;
  }

  @override
  Future<CartResponse> clearCart(ClearCartParams params) async {
    try {
      final response = await remoteDataSource.clearCart(params);
      final cartResponse = CartResponse.fromJson(response);
      await SecureStorage.saveCartData('', isFood: params.isFood);
      await SecureStorage.deleteCartData(isFood: params.isFood);
      if (params.isFood) {
        await SecureStorage.saveSelectedCouponCode('');
        await SecureStorage.saveAppliedWalletPoints(0);
        await SecureStorage.saveSelectedVendorUuid('');
        await SecureStorage.saveSelectedVendorName('');
        await SecureStorage.saveSelectedVendorImage('');
      }
      return cartResponse;
    } catch (e) {
      await SecureStorage.saveCartData('', isFood: params.isFood);
      await SecureStorage.deleteCartData(isFood: params.isFood);
      if (params.isFood) {
        await SecureStorage.saveSelectedCouponCode('');
        await SecureStorage.saveAppliedWalletPoints(0);
        await SecureStorage.saveSelectedVendorUuid('');
        await SecureStorage.saveSelectedVendorName('');
        await SecureStorage.saveSelectedVendorImage('');
      }
      return CartResponse(
        status: 200,
        message: 'Cart cleared',
        data: CartData(items: [], totalItems: 0),
      );
    }
  }

  @override
  Future<CartResponse> validateAddress(ValidateAddressParams params) async {
    final response = await remoteDataSource.validateAddress(params);
    return CartResponse.fromJson(response);
  }

  @override
  Future<CartResponse> removeCartItem(RemoveCartItemParams params) async {
    cd.isFoodCart = params.isFood;
    final response = await remoteDataSource.removeCartItem(params);
    final cartResponse = CartResponse.fromJson(response);
    if (cartResponse.status == 200 && cartResponse.data != null) {
      await SecureStorage.saveCartData(
        jsonEncode(cartResponse.toJson()),
        isFood: params.isFood,
      );
    }
    return cartResponse;
  }

  @override
  Future<CouponListResponse> getAvailableCoupons(
    GetAvailableCouponsParams params,
  ) async {
    if (params.isFood) {
      try {
        final vendorUuid = await SecureStorage.getSelectedVendorUuid();
        final finalVendorUuid = (vendorUuid != null && vendorUuid.isNotEmpty)
            ? vendorUuid
            : "808b9522-a496-463b-8bc6-037850463bed";

        double cartTotal = 0.0;
        final localData = await SecureStorage.getCartData(isFood: true);
        if (localData != null && localData.isNotEmpty) {
          final cartResponse = CartResponse.fromJson(jsonDecode(localData));
          if (cartResponse.data != null && cartResponse.data!.items != null) {
            for (final item in cartResponse.data!.items!) {
              cartTotal += item.price * item.quantity;
            }
          }
        }

        final couponsData = await remoteDataSource.fetchAvailableFoodCoupons(
          GetAvailableFoodCouponsParams(vendorUuid: finalVendorUuid),
        );
        final List<CouponModel> mappedCoupons = couponsData.map((cMap) {
          final c = cMap as Map<String, dynamic>;
          final double orderVal = (c['order_value'] as num?)?.toDouble() ?? 0.0;
          final double discVal = (c['disc_value'] as num?)?.toDouble() ?? 0.0;
          final double? capLimit = (c['cap_limit'] as num?)?.toDouble();
          final String couponType = c['coupon_type'] ?? '';

          final bool isApplicable = cartTotal >= orderVal;
          final double minOrderNeeded = cartTotal < orderVal
              ? orderVal - cartTotal
              : 0.0;

          double discountPreview = 0.0;
          if (isApplicable) {
            if (couponType == 'percentile') {
              discountPreview = cartTotal * (discVal / 100.0);
              if (capLimit != null &&
                  capLimit > 0 &&
                  discountPreview > capLimit) {
                discountPreview = capLimit;
              }
            } else {
              discountPreview = discVal;
            }
          }

          return CouponModel(
            couponCode: c['coupon_code'] ?? '',
            couponType: couponType,
            discValue: discVal,
            capLimit: capLimit,
            orderValue: orderVal,
            couponDescription: c['coupon_description'],
            termscondition: c['termscondition'],
            startDate: c['start_date'] ?? c['valid_from'] ?? c['valid_start'],
            expiryDate:
                c['expiry_date'] ??
                c['end_date'] ??
                c['valid_until'] ??
                c['valid_to'] ??
                c['valid_till'],
            isApplicable: isApplicable,
            minOrderNeeded: minOrderNeeded,
            discountPreview: discountPreview,
          );
        }).toList();

        return CouponListResponse(
          status: 200,
          message: "OK",
          data: mappedCoupons,
        );
      } catch (e) {
        return CouponListResponse(status: 500, message: e.toString());
      }
    }

    final response = await remoteDataSource.getAvailableCoupons(params);
    return CouponListResponse.fromJson(response);
  }

  @override
  Future<ApplyCouponResponse> applyCoupon(ApplyCouponParams params) async {
    cd.isFoodCart = params.isFood;
    final response = await remoteDataSource.applyCoupon(params);
    return ApplyCouponResponse.fromJson(response);
  }

  @override
  Future<ApplyCouponResponse> removeCoupon(RemoveCouponParams params) async {
    cd.isFoodCart = params.isFood;
    final response = await remoteDataSource.removeCoupon(params);
    return ApplyCouponResponse.fromJson(response);
  }

  @override
  Future<ValidateCouponResponse> validateCoupon(
    ValidateCouponParams params,
  ) async {
    cd.isFoodCart = params.isFood;
    final response = await remoteDataSource.validateCoupon(params);
    return ValidateCouponResponse.fromJson(response);
  }

  // --- Checkout ---
  @override
  Future<Either<Failure, List<SlotModel>>> getAvailableSlots(
    NoParams params,
  ) async {
    try {
      final response = await remoteDataSource.getAvailableSlots(params);
      if (response['status'] == 200 || response['status'] == true) {
        dynamic rawData = response['data'];
        List<dynamic> slotList = [];
        if (rawData is List) {
          slotList = rawData;
        } else if (rawData is Map) {
          if (rawData['slots'] is List) {
            slotList = rawData['slots'];
          } else if (rawData['results'] is List) {
            slotList = rawData['results'];
          } else if (rawData['data'] is List) {
            slotList = rawData['data'];
          }
        }
        final List<SlotModel> slots = slotList
            .whereType<Map<String, dynamic>>()
            .map((e) => SlotModel.fromJson(e))
            .toList();
        return Right(slots);
      }
      return Left(
        ServerFailure(response['message'] ?? 'Failed to fetch slots'),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, OrderSettingsModel>> getOrderSettings(
    NoParams params,
  ) async {
    try {
      final response = await remoteDataSource.getOrderSettings(params);
      if (response['status'] == 200 || response['status'] == true) {
        dynamic data = response['data'];
        if (data is List && data.isNotEmpty) {
          final first = data.first;
          if (first is Map<String, dynamic>) {
            return Right(OrderSettingsModel.fromJson(first));
          } else if (first is Map) {
            return Right(
              OrderSettingsModel.fromJson(Map<String, dynamic>.from(first)),
            );
          }
        } else if (data is Map) {
          if (data['results'] is List && (data['results'] as List).isNotEmpty) {
            final first = (data['results'] as List).first;
            if (first is Map<String, dynamic>) {
              return Right(OrderSettingsModel.fromJson(first));
            } else if (first is Map) {
              return Right(
                OrderSettingsModel.fromJson(Map<String, dynamic>.from(first)),
              );
            }
          }
          if (data is Map<String, dynamic>) {
            return Right(OrderSettingsModel.fromJson(data));
          } else {
            return Right(
              OrderSettingsModel.fromJson(Map<String, dynamic>.from(data)),
            );
          }
        }
      }
      return Left(
        ServerFailure(response['message'] ?? 'Failed to fetch settings'),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, PlaceOrderResponseModel>> placeOrder(
    PlaceOrderParams params,
  ) async {
    try {
      final response = await remoteDataSource.placeOrder(params);
      if (response['status'] == 200 || response['status'] == true) {
        return Right(PlaceOrderResponseModel.fromJson(response['data']));
      }
      return Left(
        ServerFailure(response['message'] ?? 'Failed to place order'),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Grocery Orders & Ratings ---
  @override
  Future<Either<Failure, OrderListResponse>> getOrdersList(
    NoParams params,
  ) async {
    try {
      final result = await remoteDataSource.getOrdersList(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, OrderDetailsModel>> getOrderDetails(
    GetOrderDetailsParams params,
  ) async {
    try {
      final result = await remoteDataSource.getOrderDetails(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, CancelOrderResponseModel>> cancelOrder(
    CancelOrderParams params,
  ) async {
    try {
      final result = await remoteDataSource.cancelOrder(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, void>> submitProductRatings(
    SubmitProductRatingsParams params,
  ) async {
    try {
      await remoteDataSource.submitProductRatings(params);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, void>> submitDeliveryRating(
    SubmitDeliveryRatingParams params,
  ) async {
    try {
      await remoteDataSource.submitDeliveryRating(params);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, OrderRatingsResponseModel>> fetchOrderRatings(
    FetchOrderRatingsParams params,
  ) async {
    try {
      final result = await remoteDataSource.fetchOrderRatings(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, OrderRatingResponseModel>> submitOrderRating(
    SubmitOrderRatingParams params,
  ) async {
    try {
      final result = await remoteDataSource.submitOrderRating(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Food Orders & Ratings ---
  @override
  Future<Either<Failure, FoodOrderListResponse>> getFoodOrdersList(
    NoParams params,
  ) async {
    try {
      final result = await remoteDataSource.getFoodOrdersList(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, FoodOrderDetailsModel>> getFoodOrderDetails(
    GetFoodOrderDetailsParams params,
  ) async {
    try {
      final result = await remoteDataSource.getFoodOrderDetails(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, FoodOrderDetailsModel>> placeFoodOrder(
    PlaceFoodOrderParams params,
  ) async {
    try {
      final result = await remoteDataSource.placeFoodOrder(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, FoodCalculateTotalsResponseModel>>
  calculateFoodOrderTotals(CalculateFoodOrderTotalsParams params) async {
    try {
      final result = await remoteDataSource.calculateFoodOrderTotals(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, FoodCancelOrderResponseModel>> cancelFoodOrder(
    CancelFoodOrderParams params,
  ) async {
    try {
      final result = await remoteDataSource.cancelFoodOrder(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Support ---
  @override
  Future<Either<Failure, List<SupportCategoryModel>>> getSupportCategories(
    bool isOrderRelated,
  ) async {
    try {
      final result = await remoteDataSource.getSupportCategories(
        isOrderRelated,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, CreateSupportTicketResponse>> createSupportTicket(
    CreateSupportTicketParams params,
  ) async {
    try {
      final result = await remoteDataSource.createSupportTicket(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SupportTicketsListResponseModel>> getSupportTickets(
    GetSupportTicketsParams params,
  ) async {
    try {
      final result = await remoteDataSource.getSupportTickets(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SupportTicketDetailsResponseModel>>
  getSupportTicketDetails(String ticketNumber) async {
    try {
      final result = await remoteDataSource.getSupportTicketDetails(
        ticketNumber,
      );
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SupportTicketReplyResponseModel>> replyToSupportTicket(
    SupportTicketReplyParams params,
  ) async {
    try {
      final result = await remoteDataSource.replyToSupportTicket(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SupportTicketReopenResponseModel>> reopenSupportTicket(
    SupportTicketReopenParams params,
  ) async {
    try {
      final result = await remoteDataSource.reopenSupportTicket(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, SupportTicketCloseResponseModel>> closeSupportTicket(
    SupportTicketCloseParams params,
  ) async {
    try {
      final result = await remoteDataSource.closeSupportTicket(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, List<dynamic>>> getAvailableFoodCoupons(
    GetAvailableFoodCouponsParams params,
  ) async {
    try {
      final result = await remoteDataSource.fetchAvailableFoodCoupons(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, void>> submitFoodVendorRating(
    SubmitFoodVendorRatingParams params,
  ) async {
    try {
      await remoteDataSource.submitFoodVendorRating(params);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, void>> submitFoodItemRatings(
    SubmitFoodItemRatingsParams params,
  ) async {
    try {
      await remoteDataSource.submitFoodItemRatings(params);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, void>> submitFoodDeliveryRating(
    SubmitFoodDeliveryRatingParams params,
  ) async {
    try {
      await remoteDataSource.submitFoodDeliveryRating(params);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, FoodOrderRatingsResponseModel>> fetchFoodOrderRatings(
    FetchFoodOrderRatingsParams params,
  ) async {
    try {
      final result = await remoteDataSource.fetchFoodOrderRatings(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Search ---
  @override
  Future<Either<Failure, GrocerySearchResponse>> searchProducts(
    SearchProductsParams params,
  ) async {
    try {
      final data = await remoteDataSource.searchProducts(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(ServerFailure(data.message ?? "Failed to search products"));
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Profile & CMS ---
  @override
  Future<Either<Failure, ProfileResponseModel>> getProfile(
    NoParams params,
  ) async {
    try {
      final result = await remoteDataSource.getProfile(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, ProfileModel>> updateProfile(
    UpdateProfileParams params,
  ) async {
    try {
      final result = await remoteDataSource.updateProfile(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, String>> deleteAccount(NoParams params) async {
    try {
      final result = await remoteDataSource.deleteAccount(params);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, CmsPageResponse>> fetchCmsPage(
    GetCmsPageParams params,
  ) async {
    try {
      final data = await remoteDataSource.fetchCmsPage(params);
      if (data.status == 200 || data.status == 201) return Right(data);
      return Left(
        ServerFailure(data.message ?? "Failed to fetch CMS page content"),
      );
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  // --- Wallet ---
  @override
  Future<WalletSummary> getWalletSummary() {
    return remoteDataSource.getWalletSummary();
  }

  @override
  Future<WalletTransactionsResponse> getWalletTransactions(
    GetWalletTransactionsParams params,
  ) {
    return remoteDataSource.getWalletTransactions(params);
  }

  @override
  Future<WalletApplyResponse> applyWallet(ApplyWalletParams params) {
    return remoteDataSource.applyWallet(params);
  }

  @override
  Future<WalletRemoveResponse> removeWallet() {
    return remoteDataSource.removeWallet();
  }

  // --- Wishlist ---
  @override
  Future<Either<Failure, WishlistToggleResponse>> toggleWishlist(
    ToggleWishlistParams params,
  ) async {
    try {
      final response = await remoteDataSource.toggleWishlist(params);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }

  @override
  Future<Either<Failure, List<WishlistItemModel>>> getWishlist(
    NoParams params,
  ) async {
    try {
      final response = await remoteDataSource.getWishlist(params);
      return Right(response.data);
    } catch (e) {
      return Left(ServerFailure(_extractErrorMessage(e)));
    }
  }
}

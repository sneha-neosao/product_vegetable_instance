import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:vegetable_product_app/core/api/api/api_helper.dart';
import 'package:vegetable_product_app/core/api/api/api_url.dart';
import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/core/usecase/usecase.dart';
import 'package:vegetable_product_app/core/utils/location_service.dart';
import 'package:vegetable_product_app/core/utils/logger.dart';
import 'package:vegetable_product_app/features/home/domain/usecase/get_entity_categories_usecase.dart';

import 'package:vegetable_product_app/remote/models/address_model/address_model.dart';
import 'package:vegetable_product_app/remote/models/address_model/places_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/auth_initiate_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/auth_verify_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/regiVerifyOtp_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/register_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/sendOtp_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/verifyOtp_model.dart';
import 'package:vegetable_product_app/remote/models/auth_model/logout_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_banner_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_entity_category_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_home_section_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/web_vendor_search_response_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/category_filters_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/homePage_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/entity_category_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/grocery_category_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/homeTab_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/home_sections_response.dart';
import 'package:vegetable_product_app/remote/models/category_model/tag_products_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/mainCategory_model.dart';
import 'package:vegetable_product_app/remote/models/category_model/slider_model.dart';
import 'package:vegetable_product_app/remote/models/checkout_model/checkout_model.dart';
import 'package:vegetable_product_app/features/cart/domain/usecase/cart_usecases.dart';
import 'package:vegetable_product_app/remote/models/support_model/support_ticket_details_model.dart';
import 'package:vegetable_product_app/remote/models/support_model/support_ticket_model.dart';
import 'package:vegetable_product_app/remote/models/order_model/food_order_model.dart';
import 'package:vegetable_product_app/remote/models/order_model/food_rating_model.dart';
import 'package:vegetable_product_app/remote/models/order_model/order_model.dart';
import 'package:vegetable_product_app/remote/models/order_model/order_rating_model.dart';
import 'package:vegetable_product_app/remote/models/product_model/product_details_model.dart';
import 'package:vegetable_product_app/remote/models/cms_model/cms_page_model.dart';
import 'package:vegetable_product_app/remote/models/profile_model/profile_model.dart';
import 'package:vegetable_product_app/remote/models/profile_model/rating_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/food_search_response_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_details_model.dart';
import 'package:vegetable_product_app/remote/models/support_model/support_category_model.dart';
import 'package:vegetable_product_app/features/food_category/data/domain/usecase/search_food_usecase.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_item_details_model.dart';
import 'package:vegetable_product_app/remote/models/vendor_model/vendor_list_model.dart';
import 'package:vegetable_product_app/remote/models/product_model/grocery_search_response_model.dart';
import 'package:vegetable_product_app/remote/models/wallet_model/wallet_model.dart';
import 'package:vegetable_product_app/remote/models/wishlist_model/wishlist_model.dart';

import 'package:vegetable_product_app/features/address/domain/usecase/address_usecases.dart';
import 'package:vegetable_product_app/features/address/domain/usecase/places_usecases.dart';
import 'package:vegetable_product_app/features/auth/domain/usecase/auth_initiate_usecase.dart';
import 'package:vegetable_product_app/features/auth/domain/usecase/auth_verify_usecase.dart';
import 'package:vegetable_product_app/features/auth/domain/usecase/regiVerifyOtp_usecase.dart';
import 'package:vegetable_product_app/features/auth/domain/usecase/register_usecase.dart';
import 'package:vegetable_product_app/features/auth/domain/usecase/sendOtp_usecase.dart';
import 'package:vegetable_product_app/features/auth/domain/usecase/verifyOtp_usecase.dart';
import 'package:vegetable_product_app/features/checkout/domain/usecase/checkout_usecases.dart';
import 'package:vegetable_product_app/features/food_category/data/domain/usecase/get_vendor_banners_usecase.dart';
import 'package:vegetable_product_app/features/food_category/data/domain/usecase/get_vendor_entity_categories_usecase.dart';
import 'package:vegetable_product_app/features/food_category/data/domain/usecase/get_vendor_home_sections_usecase.dart';
import 'package:vegetable_product_app/features/food_category/data/domain/usecase/search_web_vendors_usecase.dart';
import 'package:vegetable_product_app/features/grocery_subCtegory/usecases/get_category_filters_usecase.dart';
import 'package:vegetable_product_app/features/grocery_subCtegory/usecases/get_category_products_usecase.dart';
import 'package:vegetable_product_app/features/grocery_subCtegory/usecases/homePage_usecase.dart';
import 'package:vegetable_product_app/features/home/domain/usecase/get_tag_products_usecase.dart';
import 'package:vegetable_product_app/features/home/domain/usecase/get_sliders_usecase.dart';
import 'package:vegetable_product_app/features/home/domain/usecase/get_grocery_categories_usecase.dart';
import 'package:vegetable_product_app/features/mainCetegories/domain/usecase/mainCategories_usecase.dart';
import 'package:vegetable_product_app/features/orders/domain/usecase/food_order_usecases.dart';
import 'package:vegetable_product_app/features/orders/domain/usecase/food_rating_usecases.dart';
import 'package:vegetable_product_app/features/orders/domain/usecase/grocery_order_usecases.dart';
import 'package:vegetable_product_app/features/orders/domain/usecase/order_rating_usecase.dart';
import 'package:vegetable_product_app/features/productDetails/domain/usecase/product_details_usecase.dart';
import 'package:vegetable_product_app/features/profile/domain/usecase/get_cms_page_usecase.dart';
import 'package:vegetable_product_app/features/profile/domain/usecase/profile_usecases.dart';
import 'package:vegetable_product_app/features/restaurant_details/domain/usecase/restaurant_details_usecases.dart';
import 'package:vegetable_product_app/features/search/domain/usecases/search_products_usecase.dart';
import 'package:vegetable_product_app/features/wallet/domain/usecase/wallet_usecases.dart';
import 'package:vegetable_product_app/features/wishlist/domain/usecase/wishlist_usecases.dart';

abstract class RemoteDataSource {
  // --- Auth ---
  Future<AuthInitiateModel> initiateAuth(AuthInitiateParams params);
  Future<AuthVerifyModel> verifyAuth(AuthVerifyParams params);
  Future<SendOtpModel> sendOtp(SendOtpParams params);
  Future<VerifyOtpModel> verifyOtp(VerifyOtpParams params);
  Future<RegisterModel> register(RegisterParams params);
  Future<RegiVerifyOtpModel> regiVerifyOtp(RegiVerifyOtpParams params);
  Future<LogoutModel> logout();

  // --- Main Categories ---
  Future<MainCategoryModel> getMainCategories(MainCategoriesParams params);

  // --- Home & Grocery Categories ---
  Future<EntityCategoryResponse> fetchEntityCategories(
    GetEntityCategoriesParams params,
  );
  Future<GroceryCategoryResponse> fetchGroceryCategories(
    GetGroceryCategoriesParams params,
  );

  // --- Grocery SubCategory / HomePage / Products ---
  Future<HomeTabsResponse> fetchHomeTabs({
    required String mainCategorySlug,
    int page = 1,
    int limit = 10,
  });
  Future<HomeSectionsResponse> fetchHomeSections({
    required String homeTabSlug,
    int page = 1,
    int limit = 10,
    bool includeEmpty = false,
    double? lat,
    double? lng,
    double? latitude,
    double? longitude,
  });
  Future<HomePageModel> fetchHomePageData(HomePageParams params);
  Future<SliderListResponse> fetchSliders(GetSlidersParams params);
  Future<HomeTagProductsResponse> fetchTagProducts(GetTagProductsParams params);
  Future<CategoryProductsResponse> fetchCategoryProducts(
    GetCategoryProductsParams params,
  );
  Future<CategoryFiltersResponse> fetchCategoryFilters(
    GetCategoryFiltersParams params,
  );
  Future<List<SubCategoryModel>> fetchSubCategoriesByCategory(
    String categorySlug,
  );

  // --- Food Category / Vendors ---
  Future<VendorBannerListResponse> fetchVendorBanners(
    GetVendorBannersParams params,
  );
  Future<VendorEntityCategoryResponse> fetchVendorEntityCategories(
    GetVendorEntityCategoriesParams params,
  );
  Future<VendorEntityCategoryFilterResponse> fetchVendorEntityCategoryFilters(
    NoParams params,
  );
  Future<VendorHomeSectionResponse> fetchVendorHomeSections(
    GetVendorHomeSectionsParams params,
  );
  Future<VendorHomeSectionFiltersResponse> fetchVendorHomeSectionFilters(
    NoParams params,
  );
  Future<WebVendorSearchResponse> searchWebVendors(
    SearchWebVendorsParams params,
  );
  Future<FoodSearchResponseModel> searchFoodAndRestaurants(
    FoodSearchParams params,
  );

  // --- Restaurant Details ---
  Future<VendorListResponse> fetchVendorList(GetVendorListParams params);
  Future<VendorDetailsResponse> fetchVendorDetails(
    GetVendorDetailsParams params,
  );
  Future<VendorItemDetailsResponse> fetchVendorItemDetails(
    GetVendorItemDetailsParams params,
  );
  Future<VendorFiltersResponse> fetchVendorFilters(
    GetVendorFiltersParams params,
  );

  // --- Product Details ---
  Future<ProductDetailsModel> fetchProductDetails(ProductDetailsParams params);

  // --- Address & Places ---
  Future<AddressListResponse> getAddressList(NoParams params);
  Future<AddressModel> addAddress(AddAddressParams params);
  Future<AddressModel> updateAddress(UpdateAddressParams params);
  Future<String> deleteAddress(DeleteAddressParams params);
  Future<List<PlacesSuggestion>> searchPlaces(SearchPlacesParams params);
  Future<PlaceDetails> getPlaceDetails(GetPlaceDetailsParams params);

  // --- Cart ---
  Future<Map<String, dynamic>> addToCart(AddToCartParams params);
  Future<Map<String, dynamic>> getCartList(GetCartListParams params);
  Future<Map<String, dynamic>> updateCart(UpdateCartParams params);
  Future<Map<String, dynamic>> clearCart(ClearCartParams params);
  Future<Map<String, dynamic>> validateAddress(ValidateAddressParams params);
  Future<Map<String, dynamic>> removeCartItem(RemoveCartItemParams params);
  Future<Map<String, dynamic>> getAvailableCoupons(
    GetAvailableCouponsParams params,
  );
  Future<Map<String, dynamic>> getAvailableFoodCoupons(
    GetAvailableFoodCouponsParams params,
  );
  Future<Map<String, dynamic>> applyCoupon(ApplyCouponParams params);
  Future<Map<String, dynamic>> removeCoupon(RemoveCouponParams params);
  Future<Map<String, dynamic>> validateCoupon(ValidateCouponParams params);

  // --- Checkout ---
  Future<Map<String, dynamic>> getAvailableSlots(NoParams params);
  Future<Map<String, dynamic>> getOrderSettings(NoParams params);
  Future<Map<String, dynamic>> placeOrder(PlaceOrderParams params);

  // --- Grocery Orders & Ratings ---
  Future<OrderListResponse> getOrdersList(NoParams params);
  Future<OrderDetailsModel> getOrderDetails(GetOrderDetailsParams params);
  Future<CancelOrderResponseModel> cancelOrder(CancelOrderParams params);
  Future<void> submitProductRatings(SubmitProductRatingsParams params);
  Future<void> submitDeliveryRating(SubmitDeliveryRatingParams params);
  Future<OrderRatingsResponseModel> fetchOrderRatings(
    FetchOrderRatingsParams params,
  );
  Future<OrderRatingResponseModel> submitOrderRating(
    SubmitOrderRatingParams params,
  );

  // --- Food Orders & Ratings ---
  Future<FoodOrderListResponse> getFoodOrdersList(NoParams params);
  Future<FoodOrderDetailsModel> getFoodOrderDetails(
    GetFoodOrderDetailsParams params,
  );
  Future<FoodOrderDetailsModel> placeFoodOrder(PlaceFoodOrderParams params);
  Future<FoodCalculateTotalsResponseModel> calculateFoodOrderTotals(
    CalculateFoodOrderTotalsParams params,
  );
  Future<FoodCancelOrderResponseModel> cancelFoodOrder(
    CancelFoodOrderParams params,
  );
  Future<List<dynamic>> fetchAvailableFoodCoupons(
    GetAvailableFoodCouponsParams params,
  );
  Future<void> submitFoodVendorRating(SubmitFoodVendorRatingParams params);
  Future<void> submitFoodItemRatings(SubmitFoodItemRatingsParams params);
  Future<void> submitFoodDeliveryRating(SubmitFoodDeliveryRatingParams params);
  Future<FoodOrderRatingsResponseModel> fetchFoodOrderRatings(
    FetchFoodOrderRatingsParams params,
  );

  // --- Search ---
  Future<GrocerySearchResponse> searchProducts(SearchProductsParams params);

  // --- Profile & CMS ---
  Future<ProfileResponseModel> getProfile(NoParams params);
  Future<ProfileModel> updateProfile(UpdateProfileParams params);
  Future<String> deleteAccount(NoParams params);
  Future<CmsPageResponse> fetchCmsPage(GetCmsPageParams params);

  // --- Wallet ---
  Future<WalletSummary> getWalletSummary();
  Future<WalletTransactionsResponse> getWalletTransactions(
    GetWalletTransactionsParams params,
  );
  Future<WalletApplyResponse> applyWallet(ApplyWalletParams params);
  Future<WalletRemoveResponse> removeWallet();

  // --- Wishlist ---
  Future<WishlistToggleResponse> toggleWishlist(ToggleWishlistParams params);
  Future<WishlistListResponse> getWishlist(NoParams params);

  // --- Support ---
  Future<List<SupportCategoryModel>> getSupportCategories(bool isOrderRelated);
  Future<CreateSupportTicketResponse> createSupportTicket(
    CreateSupportTicketParams params,
  );
  Future<SupportTicketsListResponseModel> getSupportTickets(
    GetSupportTicketsParams params,
  );
  Future<SupportTicketDetailsResponseModel> getSupportTicketDetails(
    String ticketNumber,
  );
  Future<SupportTicketReplyResponseModel> replyToSupportTicket(
    SupportTicketReplyParams params,
  );
  Future<SupportTicketReopenResponseModel> reopenSupportTicket(
    SupportTicketReopenParams params,
  );
  Future<SupportTicketCloseResponseModel> closeSupportTicket(
    SupportTicketCloseParams params,
  );
}

class RemoteDataSourceImpl implements RemoteDataSource {
  final ApiHelper apiHelper;
  final Dio dio;

  RemoteDataSourceImpl(this.apiHelper, this.dio);

  double _fmt(double val) => double.parse(val.toStringAsFixed(6));

  // --- Auth ---
  @override
  Future<AuthInitiateModel> initiateAuth(AuthInitiateParams params) async {
    final phone = params.phoneNumber.startsWith('+')
        ? params.phoneNumber
        : '+91${params.phoneNumber}';
    logger.i("🌐 API CALL → Initiate Auth: $phone");
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.authInitiate,
      data: {"phone_number": phone},
    );
    if (response is Map<String, dynamic>) {
      return AuthInitiateModel.fromJson(response);
    }
    return AuthInitiateModel.fromJson({});
  }

  @override
  Future<AuthVerifyModel> verifyAuth(AuthVerifyParams params) async {
    logger.i("🌐 API CALL → Verify Auth");
    final Map<String, dynamic> body = {};
    if (params.idToken != null && params.idToken!.isNotEmpty) {
      body["id_token"] = params.idToken;
    }
    if (params.phoneNumber != null && params.phoneNumber!.isNotEmpty) {
      body["phone_number"] = params.phoneNumber;
    }
    if (params.otp != null && params.otp!.isNotEmpty) {
      body["otp"] = params.otp;
    }

    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.authVerify,
      data: body,
    );
    if (response is Map<String, dynamic>) {
      return AuthVerifyModel.fromJson(response);
    }
    return AuthVerifyModel.fromJson({});
  }

  @override
  Future<SendOtpModel> sendOtp(SendOtpParams params) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.sendOtp,
      data: {"mobile": params.mobile},
    );
    return SendOtpModel.fromJson(response);
  }

  @override
  Future<VerifyOtpModel> verifyOtp(VerifyOtpParams params) async {
    logger.i("🌐 API CALL → Verify OTP");
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.verifyOtp,
      data: {"mobile": params.mobile, "otp": params.otp},
    );
    return VerifyOtpModel.fromJson(response);
  }

  @override
  Future<RegisterModel> register(RegisterParams params) async {
    final formattedMobile = params.mobile.startsWith("+91")
        ? params.mobile.substring(3)
        : params.mobile;
    logger.i("🌐 API CALL → Register");
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.register,
      data: {
        "name": params.name,
        "email": params.email,
        "contact": formattedMobile,
      },
    );
    return RegisterModel.fromJson(response);
  }

  @override
  Future<RegiVerifyOtpModel> regiVerifyOtp(RegiVerifyOtpParams params) async {
    logger.i("🌐 API CALL → Register Verify OTP");
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.regiVerifyOtp,
      data: {"mobile": params.mobile, "otp": params.otp},
    );
    return RegiVerifyOtpModel.fromJson(response);
  }

  @override
  Future<LogoutModel> logout() async {
    logger.i("🌐 API CALL → Logout");
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.logout,
    );
    return LogoutModel.fromJson(response);
  }

  // --- Main Categories ---
  @override
  Future<MainCategoryModel> getMainCategories(
    MainCategoriesParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.mainCategories(params.page, params.limit),
    );
    return MainCategoryModel.fromJson(response);
  }

  // --- Home & Grocery Categories ---
  @override
  Future<EntityCategoryResponse> fetchEntityCategories(
    GetEntityCategoriesParams params,
  ) async {
    final url = ApiUrl.entityCategoriesList(
      page: params.page,
      limit: params.limit,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return EntityCategoryResponse.fromJson(response);
  }

  @override
  Future<GroceryCategoryResponse> fetchGroceryCategories(
    GetGroceryCategoriesParams params,
  ) async {
    final url = ApiUrl.groceryCategories(
      page: params.page,
      limit: params.limit,
      mainCategorySlug: params.mainCategorySlug,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return GroceryCategoryResponse.fromJson(response);
  }

  // --- Grocery SubCategory / HomePage / Products ---
  @override
  Future<HomeTabsResponse> fetchHomeTabs({
    required String mainCategorySlug,
    int page = 1,
    int limit = 10,
  }) async {
    final url = ApiUrl.homeTabsList(
      mainCategorySlug: mainCategorySlug,
      page: page,
      limit: limit,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return HomeTabsResponse.fromJson(response);
  }

  @override
  Future<HomeSectionsResponse> fetchHomeSections({
    required String homeTabSlug,
    int page = 1,
    int limit = 10,
    bool includeEmpty = false,
    double? lat,
    double? lng,
    double? latitude,
    double? longitude,
  }) async {
    final double? finalLat =
        lat ?? latitude ?? locationService.locationNotifier.value?.lat;
    final double? finalLng =
        lng ?? longitude ?? locationService.locationNotifier.value?.lng;
    final url = ApiUrl.homeSectionsList(
      homeTabSlug: homeTabSlug,
      page: page,
      limit: limit,
      includeEmpty: includeEmpty,
      lat: finalLat,
      lng: finalLng,
      latitude: finalLat,
      longitude: finalLng,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return HomeSectionsResponse.fromJson(response);
  }

  @override
  Future<HomePageModel> fetchHomePageData(HomePageParams params) async {
    final url = ApiUrl.homePage(
      mainCategorySlug: params.mainCategorySlug,
      homeTabSlug: params.homeTabSlug,
      lat: params.lat,
      lng: params.lng,
      q: params.q,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return HomePageModel.fromJson(response);
  }

  @override
  Future<SliderListResponse> fetchSliders(GetSlidersParams params) async {
    final url = ApiUrl.sliders(page: params.page, limit: params.limit);
    final response = await apiHelper.execute(method: Method.get, url: url);
    return SliderListResponse.fromJson(response);
  }

  @override
  Future<HomeTagProductsResponse> fetchTagProducts(
    GetTagProductsParams params,
  ) async {
    final url = ApiUrl.homeTagProducts(
      lat: params.lat,
      lng: params.lng,
      productsPerTag: params.productsPerTag,
      tagSlug: params.tagSlug,
      q: params.q,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return HomeTagProductsResponse.fromJson(response);
  }

  @override
  Future<CategoryProductsResponse> fetchCategoryProducts(
    GetCategoryProductsParams params,
  ) async {
    final url = ApiUrl.categoryProducts(
      lat: params.lat,
      lng: params.lng,
      categorySlug: params.categorySlug,
      subCategoryUuId: params.subCategoryUuId,
      tagUuId: params.tagUuId,
      sortBy: params.sortBy,
      page: params.page,
      limit: params.limit,
    );
    final token = await SecureStorage.getAccessToken();
    final options = token != null
        ? Options(headers: {'Authorization': 'Bearer $token'})
        : null;
    final response = await apiHelper.execute(
      method: Method.get,
      url: url,
      options: options,
    );
    return CategoryProductsResponse.fromJson(response);
  }

  @override
  Future<CategoryFiltersResponse> fetchCategoryFilters(
    GetCategoryFiltersParams params,
  ) async {
    final url = ApiUrl.categoryFilters(categorySlug: params.categorySlug);
    final response = await apiHelper.execute(method: Method.get, url: url);
    return CategoryFiltersResponse.fromJson(response);
  }

  @override
  Future<List<SubCategoryModel>> fetchSubCategoriesByCategory(
    String categorySlug,
  ) async {
    final url = ApiUrl.subCategoriesByCategory(categorySlug: categorySlug);
    final response = await apiHelper.execute(method: Method.get, url: url);
    if (response['data'] is List) {
      return (response['data'] as List)
          .map((e) => SubCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  // --- Food Category / Vendors ---
  @override
  Future<VendorBannerListResponse> fetchVendorBanners(
    GetVendorBannersParams params,
  ) async {
    final url = ApiUrl.vendorBanners(
      lat: params.lat ?? 0.0,
      lng: params.lng ?? 0.0,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorBannerListResponse.fromJson(response);
  }

  @override
  Future<VendorEntityCategoryResponse> fetchVendorEntityCategories(
    GetVendorEntityCategoriesParams params,
  ) async {
    final String url =
        (params.entityCategoryUuid != null &&
            params.entityCategoryUuid!.isNotEmpty)
        ? ApiUrl.vendorEntityCategoryList(
            entityCategoryUuid: params.entityCategoryUuid!,
            lat: params.lat ?? 0.0,
            lng: params.lng ?? 0.0,
            sortBy: params.sortBy,
            foodType: params.foodType,
          )
        : ApiUrl.vendorEntityCategoryCategoriesList;
    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorEntityCategoryResponse.fromJson(response);
  }

  @override
  Future<VendorEntityCategoryFilterResponse> fetchVendorEntityCategoryFilters(
    NoParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.vendorEntityCategoryFilters,
    );
    return VendorEntityCategoryFilterResponse.fromJson(response);
  }

  @override
  Future<VendorHomeSectionResponse> fetchVendorHomeSections(
    GetVendorHomeSectionsParams params,
  ) async {
    String url =
        "${ApiUrl.baseUrl}/web/vendor_home_sections/list?lat=${params.lat}&lng=${params.lng}";
    if (params.sortBy != null && params.sortBy!.isNotEmpty)
      url += "&sort_by=${params.sortBy}";
    if (params.foodType != null && params.foodType!.isNotEmpty) {
      url += "&food_type=${params.foodType}";
    }

    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorHomeSectionResponse.fromJson(response);
  }

  @override
  Future<VendorHomeSectionFiltersResponse> fetchVendorHomeSectionFilters(
    NoParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: "${ApiUrl.baseUrl}/web/vendor_home_sections/filters",
    );
    return VendorHomeSectionFiltersResponse.fromJson(response);
  }

  @override
  Future<WebVendorSearchResponse> searchWebVendors(
    SearchWebVendorsParams params,
  ) async {
    final url = ApiUrl.searchWebVendors(
      page: params.page,
      limit: params.limit,
      query: params.query,
      lat: params.lat,
      lng: params.lng,
    );
    final token = await SecureStorage.getAccessToken();
    final options = token != null
        ? Options(headers: {'Authorization': 'Bearer $token'})
        : null;
    final response = await apiHelper.execute(
      method: Method.get,
      url: url,
      options: options,
    );
    return WebVendorSearchResponse.fromJson(response);
  }

  @override
  Future<FoodSearchResponseModel> searchFoodAndRestaurants(
    FoodSearchParams params,
  ) async {
    final url = ApiUrl.foodSearch(
      query: params.query,
      lat: params.lat,
      lng: params.lng,
      page: params.page,
      limit: params.limit,
      itemLimit: params.itemLimit,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return FoodSearchResponseModel.fromJson(response);
  }

  // --- Restaurant Details ---
  @override
  Future<VendorListResponse> fetchVendorList(GetVendorListParams params) async {
    final double finalLat =
        params.lat ?? locationService.locationNotifier.value?.lat ?? 0.0;
    final double finalLng =
        params.lng ?? locationService.locationNotifier.value?.lng ?? 0.0;
    final url = ApiUrl.webVendorsList(
      limit: params.limit,
      page: params.page,
      vendorId: params.vendorId,
      lat: finalLat,
      lng: finalLng,
      sortBy: params.sortBy,
      foodType: params.foodType,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorListResponse.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<VendorDetailsResponse> fetchVendorDetails(
    GetVendorDetailsParams params,
  ) async {
    final double finalLat =
        params.lat ?? locationService.locationNotifier.value?.lat ?? 0.0;
    final double finalLng =
        params.lng ?? locationService.locationNotifier.value?.lng ?? 0.0;
    final url = ApiUrl.webVendorDetails(
      vendorId: params.vendorId,
      lat: finalLat,
      lng: finalLng,
      sortBy: params.sortBy,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorDetailsResponse.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<VendorItemDetailsResponse> fetchVendorItemDetails(
    GetVendorItemDetailsParams params,
  ) async {
    final double finalLat =
        params.lat ?? locationService.locationNotifier.value?.lat ?? 0.0;
    final double finalLng =
        params.lng ?? locationService.locationNotifier.value?.lng ?? 0.0;
    final url = ApiUrl.webVendorItemDetails(
      params.vendorItemId,
      lat: finalLat,
      lng: finalLng,
    );
    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorItemDetailsResponse.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<VendorFiltersResponse> fetchVendorFilters(
    GetVendorFiltersParams params,
  ) async {
    final url = ApiUrl.webVendorFilters(vendorId: params.vendorId);
    final response = await apiHelper.execute(method: Method.get, url: url);
    return VendorFiltersResponse.fromJson(response as Map<String, dynamic>);
  }

  // --- Product Details ---
  @override
  Future<ProductDetailsModel> fetchProductDetails(
    ProductDetailsParams params,
  ) async {
    final double finalLat =
        params.lat ?? locationService.locationNotifier.value?.lat ?? 0.0;
    final double finalLng =
        params.lng ?? locationService.locationNotifier.value?.lng ?? 0.0;
    final response = await apiHelper.execute(
      url: ApiUrl.productDetails(
        slug: params.slug,
        lat: finalLat,
        lng: finalLng,
      ),
      method: Method.get,
    );
    return ProductDetailsModel.fromJson(response as Map<String, dynamic>);
  }

  // --- Address & Places ---
  @override
  Future<AddressListResponse> getAddressList(NoParams params) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.addressList,
    );
    final data = response['data'];
    if (data == null) return AddressListResponse(total: 0, addresses: []);
    return AddressListResponse.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<AddressModel> addAddress(AddAddressParams params) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.addAddress,
      data: params.address.toJson(),
    );
    final data = response['data'];
    if (data == null)
      throw Exception("Server returned null data for added address");
    return AddressModel.fromJson(
      data as Map<String, dynamic>,
      message: response['message'],
    );
  }

  @override
  Future<AddressModel> updateAddress(UpdateAddressParams params) async {
    final response = await apiHelper.execute(
      method: Method.put,
      url: ApiUrl.updateAddress(params.uuId),
      data: params.address.toJson(),
    );
    final data = response['data'];
    if (data == null)
      throw Exception("Server returned null data for updated address");
    return AddressModel.fromJson(
      data as Map<String, dynamic>,
      message: response['message'],
    );
  }

  @override
  Future<String> deleteAddress(DeleteAddressParams params) async {
    final response = await apiHelper.execute(
      method: Method.delete,
      url: ApiUrl.deleteAddress(params.uuId),
    );
    return response['message'] ?? 'Address deleted successfully';
  }

  @override
  Future<List<PlacesSuggestion>> searchPlaces(SearchPlacesParams params) async {
    final response = await dio.get(ApiUrl.placesAutocomplete(params.query));
    final data = response.data as Map<String, dynamic>;
    final status = data['status'] as String? ?? '';
    if (status != 'OK' && status != 'ZERO_RESULTS') {
      throw Exception('Places API error: $status');
    }
    final predictions = data['predictions'] as List<dynamic>? ?? [];
    return predictions
        .cast<Map<String, dynamic>>()
        .map(PlacesSuggestion.fromJson)
        .toList();
  }

  @override
  Future<PlaceDetails> getPlaceDetails(GetPlaceDetailsParams params) async {
    final response = await dio.get(ApiUrl.placeDetails(params.placeId));
    final data = response.data as Map<String, dynamic>;
    final status = data['status'] as String? ?? '';
    if (status != 'OK') throw Exception('Place Details API error: $status');
    return PlaceDetails.fromJson(params.placeId, data);
  }

  // --- Cart ---
  @override
  Future<Map<String, dynamic>> addToCart(AddToCartParams params) async {
    final Map<String, dynamic> body = {
      "quantity": params.quantity,
      "lat": _fmt(params.lat),
      "lng": _fmt(params.lng),
    };
    if (params.isFood ||
        (params.addonData != null && params.addonData!.isNotEmpty) ||
        (params.addonIds != null && params.addonIds!.isNotEmpty)) {
      body["vendor_item_id"] = params.productVariantId;
      if (params.addonIds != null && params.addonIds!.isNotEmpty)
        body["addon_id"] = params.addonIds;
      if (params.addonData != null && params.addonData!.isNotEmpty)
        body["addon_data"] = params.addonData;
    } else {
      body["product_variant_id"] = params.productVariantId;
    }
    return await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.addToCart,
      data: body,
    );
  }

  @override
  Future<Map<String, dynamic>> getCartList(GetCartListParams params) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.cartList,
      data: {"lat": _fmt(params.lat), "lng": _fmt(params.lng)},
    );
  }

  @override
  Future<Map<String, dynamic>> updateCart(UpdateCartParams params) async {
    final Map<String, dynamic> body = {
      "cart_item_id": params.cartItemId,
      "quantity": params.quantity,
      "lat": _fmt(params.lat),
      "lng": _fmt(params.lng),
    };

    if (params.vendorItemId != null && params.vendorItemId! > 0) {
      body["vendor_item_id"] = params.vendorItemId;
    }
    if (params.productVariantId != null && params.productVariantId! > 0) {
      body["product_variant_id"] = params.productVariantId;
    }

    dynamic processAddonId(dynamic raw) {
      if (raw == null) return null;
      if (raw is List) {
        final filtered = raw.where((e) => e != null).toList();
        return filtered.isNotEmpty ? filtered : null;
      }
      if (raw is String) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) return null;
        if (trimmed.startsWith('[')) {
          try {
            return jsonDecode(trimmed);
          } catch (_) {}
        }
        final parsed = trimmed
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toList();
        return parsed.isNotEmpty ? parsed : trimmed;
      }
      return raw;
    }

    dynamic processAddonData(dynamic raw) {
      if (raw == null) return null;
      if (raw is List) {
        return raw.isNotEmpty ? raw : null;
      }
      if (raw is String) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) return null;
        try {
          return jsonDecode(trimmed);
        } catch (_) {}
      }
      return raw;
    }

    final formattedAddonId = processAddonId(params.addonId);
    final formattedAddonData = processAddonData(params.addonData);

    if (formattedAddonId != null) {
      body["addon_id"] = formattedAddonId;
      body["addon_ids"] = formattedAddonId;
    }
    if (formattedAddonData != null) {
      body["addon_data"] = formattedAddonData;
    }

    logger.i('➡️ updateCart payload data: $body');

    return await apiHelper.execute(
      method: Method.put,
      url: ApiUrl.updateCart,
      data: body,
    );
  }

  @override
  Future<Map<String, dynamic>> clearCart(ClearCartParams params) async {
    return await apiHelper.execute(
      method: Method.delete,
      url: ApiUrl.clearCart,
    );
  }

  @override
  Future<Map<String, dynamic>> validateAddress(
    ValidateAddressParams params,
  ) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.validateAddress,
      data: {"address_uu_id": params.addressUuid},
    );
  }

  @override
  Future<Map<String, dynamic>> removeCartItem(
    RemoveCartItemParams params,
  ) async {
    return await apiHelper.execute(
      method: Method.delete,
      url: ApiUrl.removeCartItem(params.cartItemId),
    );
  }

  @override
  Future<Map<String, dynamic>> getAvailableCoupons(
    GetAvailableCouponsParams params,
  ) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.availableCoupons,
    );
  }

  @override
  Future<Map<String, dynamic>> getAvailableFoodCoupons(
    GetAvailableFoodCouponsParams params,
  ) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.foodAvailableCoupons(params.vendorUuid),
    );
  }

  @override
  Future<Map<String, dynamic>> applyCoupon(ApplyCouponParams params) async {
    return await apiHelper.execute(
      method: Method.post,
      url: "${ApiUrl.applyCoupon}?coupon_code=${params.couponCode}",
    );
  }

  @override
  Future<Map<String, dynamic>> removeCoupon(RemoveCouponParams params) async {
    return await apiHelper.execute(
      method: Method.delete,
      url: ApiUrl.removeCoupon,
    );
  }

  @override
  Future<Map<String, dynamic>> validateCoupon(
    ValidateCouponParams params,
  ) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.validateCoupon(params.code),
    );
  }

  // --- Checkout ---
  @override
  Future<Map<String, dynamic>> getAvailableSlots(NoParams params) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.slotsAvailable,
    );
  }

  @override
  Future<Map<String, dynamic>> getOrderSettings(NoParams params) async {
    return await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.orderSettingsList,
    );
  }

  @override
  Future<Map<String, dynamic>> placeOrder(PlaceOrderParams params) async {
    final String platform = defaultTargetPlatform == TargetPlatform.iOS
        ? "IOS"
        : defaultTargetPlatform == TargetPlatform.android
        ? "ANDROID"
        : "ANDROID";

    final data = {
      "payment_mode": params.paymentMode,
      "address_uu_id": params.addressUuid,
      "platform": platform,
      if (params.slotUuid != null && params.slotUuid!.isNotEmpty)
        "slot_uu_id": params.slotUuid,
      if (params.customerNote != null && params.customerNote!.isNotEmpty)
        "customer_note": params.customerNote,
      if (params.couponCode != null && params.couponCode!.isNotEmpty)
        "coupon_code": params.couponCode,
    };
    return await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.placeOrder,
      data: data,
    );
  }

  // --- Grocery Orders & Ratings ---
  @override
  Future<OrderListResponse> getOrdersList(NoParams params) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.ordersList(),
    );
    return OrderListResponse.fromJson(response);
  }

  @override
  Future<OrderDetailsModel> getOrderDetails(
    GetOrderDetailsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.orderDetails(params.uuId),
    );
    return OrderDetailsModel.fromJson(response);
  }

  @override
  Future<CancelOrderResponseModel> cancelOrder(CancelOrderParams params) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.cancelOrder,
      data: {'uu_id': params.uuId, 'note': params.note},
    );
    return CancelOrderResponseModel.fromJson(response);
  }

  @override
  Future<void> submitProductRatings(SubmitProductRatingsParams params) async {
    await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.productRatings,
      data: {
        'order_uu_id': params.orderUuId,
        'ratings': params.ratings.map((e) => e.toJson()).toList(),
      },
    );
  }

  @override
  Future<void> submitDeliveryRating(SubmitDeliveryRatingParams params) async {
    await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.deliveryRating,
      data: {
        'order_uu_id': params.orderUuId,
        'rating': params.rating,
        'review': params.review,
      },
    );
  }

  @override
  Future<OrderRatingsResponseModel> fetchOrderRatings(
    FetchOrderRatingsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.fetchOrderRatings(params.orderUuId),
    );
    return OrderRatingsResponseModel.fromJson(response);
  }

  @override
  Future<OrderRatingResponseModel> submitOrderRating(
    SubmitOrderRatingParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.orderRating,
      data: {
        'order_uu_id': params.orderUuId,
        'rating': params.rating == params.rating.toInt()
            ? params.rating.toInt()
            : params.rating,
        'review': params.review,
      },
    );
    return OrderRatingResponseModel.fromJson(response);
  }

  // --- Food Orders & Ratings ---
  @override
  Future<FoodOrderListResponse> getFoodOrdersList(NoParams params) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.foodOrdersList(),
    );
    return FoodOrderListResponse.fromJson(response);
  }

  @override
  Future<FoodOrderDetailsModel> getFoodOrderDetails(
    GetFoodOrderDetailsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.foodOrderDetails(params.uuId),
    );
    return FoodOrderDetailsModel.fromJson(response);
  }

  @override
  Future<FoodOrderDetailsModel> placeFoodOrder(
    PlaceFoodOrderParams params,
  ) async {
    final String platform = defaultTargetPlatform == TargetPlatform.iOS
        ? "IOS"
        : defaultTargetPlatform == TargetPlatform.android
        ? "ANDROID"
        : "ANDROID";

    final body = {
      if (params.vendorId > 0) "vendor_id": params.vendorId,
      "customer_uu_id": params.customerUuid,
      "address_uu_id": params.addressUuid,
      "platform": platform,
      if (params.lat != null) "lat": params.lat,
      if (params.lng != null) "lng": params.lng,
      if (params.couponCode != null && params.couponCode!.isNotEmpty)
        "coupon_code": params.couponCode,
      if (params.applyWalletPoints != null && params.applyWalletPoints! > 0)
        "apply_wallet_points": params.applyWalletPoints,
      "payment_mode": params.paymentMode,
      if (params.customerNote != null && params.customerNote!.isNotEmpty)
        "customer_note": params.customerNote,
      "items": params.items,
    };
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.foodPlaceOrder,
      data: body,
    );
    return FoodOrderDetailsModel.fromJson(response);
  }

  @override
  Future<FoodCalculateTotalsResponseModel> calculateFoodOrderTotals(
    CalculateFoodOrderTotalsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.foodCalculateTotals,
      data: params.toJson(),
    );
    return FoodCalculateTotalsResponseModel.fromJson(response);
  }

  @override
  Future<FoodCancelOrderResponseModel> cancelFoodOrder(
    CancelFoodOrderParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.foodCancelOrder,
      data: {'uu_id': params.uuId, 'note': params.note},
    );
    return FoodCancelOrderResponseModel.fromJson(response);
  }

  @override
  Future<List<dynamic>> fetchAvailableFoodCoupons(
    GetAvailableFoodCouponsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.foodAvailableCoupons(params.vendorUuid),
    );
    return (response != null && response['data'] != null)
        ? (response['data'] as List<dynamic>)
        : [];
  }

  @override
  Future<void> submitFoodVendorRating(
    SubmitFoodVendorRatingParams params,
  ) async {
    await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.foodVendorRating,
      data: {
        'order_uu_id': params.orderUuId,
        'rating': params.rating,
        'review': params.review,
      },
    );
  }

  @override
  Future<void> submitFoodItemRatings(SubmitFoodItemRatingsParams params) async {
    await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.foodItemRatings,
      data: {
        'order_uu_id': params.orderUuId,
        'ratings': params.ratings.map((e) => e.toJson()).toList(),
      },
    );
  }

  @override
  Future<void> submitFoodDeliveryRating(
    SubmitFoodDeliveryRatingParams params,
  ) async {
    await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.foodDeliveryRating,
      data: {
        'order_uu_id': params.orderUuId,
        'rating': params.rating,
        'review': params.review,
      },
    );
  }

  @override
  Future<FoodOrderRatingsResponseModel> fetchFoodOrderRatings(
    FetchFoodOrderRatingsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.fetchFoodOrderRatings(params.orderUuId),
    );
    return FoodOrderRatingsResponseModel.fromJson(response);
  }

  // --- Search ---
  @override
  Future<GrocerySearchResponse> searchProducts(
    SearchProductsParams params,
  ) async {
    final double finalLat =
        params.lat ?? locationService.locationNotifier.value?.lat ?? 0.0;
    final double finalLng =
        params.lng ?? locationService.locationNotifier.value?.lng ?? 0.0;
    final url = ApiUrl.searchGroceryProducts(
      query: params.query,
      lat: finalLat,
      lng: finalLng,
      page: params.page,
      limit: params.limit,
    );
    final token = await SecureStorage.getAccessToken();
    final options = token != null
        ? Options(headers: {'Authorization': 'Bearer $token'})
        : null;
    final response = await apiHelper.execute(
      method: Method.get,
      url: url,
      options: options,
    );
    return GrocerySearchResponse.fromJson(response);
  }

  // --- Profile & CMS ---
  @override
  Future<ProfileResponseModel> getProfile(NoParams params) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.profileList,
    );
    return ProfileResponseModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<ProfileModel> updateProfile(UpdateProfileParams params) async {
    final Map<String, dynamic> formMap = {
      'name': params.name,
      'email': params.email,
      'contact': params.contact,
      'alternate_number': params.alternateNumber ?? '',
    };
    if (params.profileImage != null) {
      formMap['profile_image'] = await MultipartFile.fromFile(
        params.profileImage!.path,
        filename: params.profileImage!.path.split('/').last,
      );
    }
    final response = await apiHelper.execute(
      method: Method.put,
      url: ApiUrl.updateProfile,
      data: FormData.fromMap(formMap),
    );
    final data = response['data'];
    return ProfileModel.fromJson(
      data as Map<String, dynamic>,
      message: response['message'] as String? ?? 'Profile updated successfully',
    );
  }

  @override
  Future<String> deleteAccount(NoParams params) async {
    final response = await apiHelper.execute(
      method: Method.delete,
      url: ApiUrl.deleteAccount,
    );
    return response['message'] as String? ?? 'Account deleted successfully';
  }

  @override
  Future<CmsPageResponse> fetchCmsPage(GetCmsPageParams params) async {
    final String url;
    if (params.pageKey == 'privacy') {
      url = ApiUrl.privacyPolicy;
    } else if (params.pageKey == 'refund') {
      url = ApiUrl.refundPolicy;
    } else if (params.pageKey == 'terms') {
      url = ApiUrl.termsAndConditions;
    } else if (params.pageKey == 'help' ||
        params.pageKey == 'support' ||
        params.pageKey == 'help_support') {
      url = ApiUrl.helpAndSupport;
    } else {
      throw Exception("Unsupported CMS page key: ${params.pageKey}");
    }
    final response = await apiHelper.execute(method: Method.get, url: url);
    return CmsPageResponse.fromJson(response);
  }

  // --- Support ---
  @override
  Future<List<SupportCategoryModel>> getSupportCategories(
    bool isOrderRelated,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.supportCategories(isOrderRelated: isOrderRelated),
    );
    if (response is List) {
      return response
          .map((e) => SupportCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (response is Map && response['data'] is List) {
      return (response['data'] as List)
          .map((e) => SupportCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<CreateSupportTicketResponse> createSupportTicket(
    CreateSupportTicketParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.supportTickets,
      data: params.toJson(),
    );
    if (response is Map<String, dynamic>) {
      return CreateSupportTicketResponse.fromJson(response);
    }
    return CreateSupportTicketResponse.fromJson({
      'status': 201,
      'message': 'Support ticket created successfully',
      'data': response,
    });
  }

  @override
  Future<SupportTicketsListResponseModel> getSupportTickets(
    GetSupportTicketsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.supportTicketsList(page: params.page, limit: params.limit),
    );
    if (response is Map<String, dynamic>) {
      return SupportTicketsListResponseModel.fromJson(response);
    }
    return SupportTicketsListResponseModel.fromJson({
      'status': 200,
      'message': 'Retrieved successfully',
      'data': response is List ? response : [],
      'pagination': {
        'total': 0,
        'page': params.page,
        'limit': params.limit,
        'total_pages': 1,
      },
    });
  }

  @override
  Future<SupportTicketDetailsResponseModel> getSupportTicketDetails(
    String ticketNumber,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.supportTicketDetails(ticketNumber),
    );
    if (response is Map<String, dynamic>) {
      return SupportTicketDetailsResponseModel.fromJson(response);
    }
    return SupportTicketDetailsResponseModel.fromJson({
      'status': 200,
      'message': 'Retrieved successfully',
      'data': response,
    });
  }

  @override
  Future<SupportTicketReplyResponseModel> replyToSupportTicket(
    SupportTicketReplyParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.supportTicketReply(params.ticketNumber),
      data: params.toJson(),
    );
    if (response is Map<String, dynamic>) {
      return SupportTicketReplyResponseModel.fromJson(response);
    }
    return SupportTicketReplyResponseModel.fromJson({
      'status': 201,
      'message': 'Reply posted successfully',
      'data': response,
    });
  }

  @override
  Future<SupportTicketReopenResponseModel> reopenSupportTicket(
    SupportTicketReopenParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.supportTicketReopen(params.ticketNumber),
      data: params.toJson(),
    );
    if (response is Map<String, dynamic>) {
      return SupportTicketReopenResponseModel.fromJson(response);
    }
    return SupportTicketReopenResponseModel.fromJson({
      'status': 200,
      'message': 'Ticket reopened successfully',
      'data': response,
    });
  }

  @override
  Future<SupportTicketCloseResponseModel> closeSupportTicket(
    SupportTicketCloseParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.supportTicketClose(params.ticketNumber),
    );
    if (response is Map<String, dynamic>) {
      return SupportTicketCloseResponseModel.fromJson(response);
    }
    return SupportTicketCloseResponseModel.fromJson({
      'status': 200,
      'message': 'Ticket closed successfully',
      'data': response,
    });
  }

  // --- Wallet ---
  @override
  Future<WalletSummary> getWalletSummary() async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.walletSummary,
    );
    return WalletSummary.fromJson(response);
  }

  @override
  Future<WalletTransactionsResponse> getWalletTransactions(
    GetWalletTransactionsParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.walletTransactions(params.page, params.limit),
    );
    return WalletTransactionsResponse.fromJson(response);
  }

  @override
  Future<WalletApplyResponse> applyWallet(ApplyWalletParams params) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.applyWallet,
      data: {"points": params.points},
    );
    return WalletApplyResponse.fromJson(response);
  }

  @override
  Future<WalletRemoveResponse> removeWallet() async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.removeWallet,
    );
    return WalletRemoveResponse.fromJson(response);
  }

  // --- Wishlist ---
  @override
  Future<WishlistToggleResponse> toggleWishlist(
    ToggleWishlistParams params,
  ) async {
    final response = await apiHelper.execute(
      method: Method.post,
      url: ApiUrl.toggleWishlist(
        params.productId,
        productVariantId: params.productVariantId,
      ),
    );
    return WishlistToggleResponse.fromJson(response['data']);
  }

  @override
  Future<WishlistListResponse> getWishlist(NoParams params) async {
    final response = await apiHelper.execute(
      method: Method.get,
      url: ApiUrl.getWishlist(),
    );
    return WishlistListResponse.fromJson(response);
  }
}

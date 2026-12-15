import '../../utils/logger.dart';

/// Centralized API endpoints and domain URLs used throughout the app.
class ApiUrl {
  const ApiUrl._();

  // static String baseUrl = 'https://myvegizapis.neosao.co.in/api/v1';
  static String baseUrl = 'https://vegedelivery.neosao.co.in/api/v1';
  // static String baseUrl = 'https://delvbackend.neosao.co.in/api/v1';

  static String networkChecker = 'https://vegedelivery.neosao.co.in/';
  // static String networkChecker = 'https://delvbackend.neosao.co.in';

  // static String baseUrl = 'http://192.168.1.83:8000/api/v1';

  static Future<void> initBaseUrl() async {
    try {} catch (e) {
      logger.e('ApiUrl.initBaseUrl error: $e');
    }
  }

  static String authInitiate = "$baseUrl/auth/initiate";
  static String authVerify = "$baseUrl/auth/verify";
  static String sendOtp = "$baseUrl/web/auth/send-otp";

  static String updateFirebaseToken = "$baseUrl/web/auth/update-firebase-token";

  static String vendorBanners({required double lat, required double lng}) =>
      "$baseUrl/web/vendor_banners/list?lat=$lat&lng=$lng";

  static String verifyOtp = "$baseUrl/web/auth/verify-otp";

  static String register = "$baseUrl/web/auth/register";

  static String regiVerifyOtp = "$baseUrl/web/auth/register/verify-otp";

  static String logout = "$baseUrl/web/auth/logout";

  static String refreshToken = "$baseUrl/web/auth/refresh";

  static String legacyRefreshToken = "$baseUrl/auth/refresh";

  static String mainCategories(int page, int limit) =>
      "$baseUrl/web/main_categories/list?page=$page&limit=$limit";

  static String sliders({int page = 1, int limit = 10}) =>
      "$baseUrl/web/web_slider/list?page=$page&limit=$limit";

  static String homePage({
    required String mainCategorySlug,
    String? homeTabSlug,
    required double lat,
    required double lng,
    String? q,
  }) {
    String url =
        "$baseUrl/web/homepage/?main_category_slug=$mainCategorySlug&lat=$lat&lng=$lng";
    if (homeTabSlug != null && homeTabSlug.isNotEmpty) {
      url += "&home_tab_slug=$homeTabSlug";
    }
    if (q != null && q.isNotEmpty) {
      url += "&q=${Uri.encodeQueryComponent(q)}";
    }
    return url;
  }

  static String homeTagProducts({
    required double lat,
    required double lng,
    int productsPerTag = 10,
    String? tagSlug,
    String? q,
  }) {
    String url =
        "$baseUrl/web/homepage/tag-products?lat=$lat&lng=$lng&products_per_tag=$productsPerTag";
    if (tagSlug != null && tagSlug.isNotEmpty) {
      url += "&tag_slug=${Uri.encodeQueryComponent(tagSlug)}";
    }
    if (q != null && q.isNotEmpty) {
      url += "&q=${Uri.encodeQueryComponent(q)}";
    }
    return url;
  }

  static String homeTabsList({
    required String mainCategorySlug,
    int page = 1,
    int limit = 10,
  }) =>
      "$baseUrl/web/home_tabs/list?main_category_slug=$mainCategorySlug&page=$page&limit=$limit";

  static String homeSectionsList({
    required String homeTabSlug,
    int page = 1,
    int limit = 10,
    bool includeEmpty = false,
    double? lat,
    double? lng,
    double? latitude,
    double? longitude,
  }) {
    final effectiveLat = lat ?? latitude;
    final effectiveLng = lng ?? longitude;
    String url =
        "$baseUrl/web/home_sections/list?home_tab_slug=$homeTabSlug&page=$page&limit=$limit&include_empty=$includeEmpty";
    if (effectiveLat != null && effectiveLng != null) {
      url +=
          "&lat=$effectiveLat&lng=$effectiveLng&latitude=$effectiveLat&longitude=$effectiveLng";
    }
    return url;
  }

  static String subCategoriesByCategory({required String categorySlug}) =>
      "$baseUrl/web/sub_categories/by-category?category_slug=$categorySlug";

  static String categoryProducts({
    required double lat,
    required double lng,
    String? categorySlug,
    String? subCategoryUuId,
    String? tagUuId,
    String? tagSlug,
    String? search,
    String? sortBy,
    int? page,
    int? limit,
  }) {
    String url =
        "$baseUrl/web/grocery-products/list-with-variants?page=${page ?? 1}&limit=${limit ?? 10}";

    if (categorySlug != null && categorySlug.isNotEmpty) {
      url += "&category_slug=$categorySlug";
    }

    if (subCategoryUuId != null && subCategoryUuId.isNotEmpty) {
      url += "&sub_category_uuid=$subCategoryUuId";
    }
    if (tagUuId != null && tagUuId.isNotEmpty) {
      url += "&tag_uu_id=$tagUuId";
    }
    if (tagSlug != null && tagSlug.isNotEmpty) {
      url += "&tag_slug=${Uri.encodeQueryComponent(tagSlug)}";
    }
    if (search != null && search.isNotEmpty) {
      url += "&search=${Uri.encodeQueryComponent(search)}";
    }
    if (sortBy != null && sortBy.isNotEmpty) {
      url += "&sort_by=$sortBy";
    }
    url += "&lat=$lat&lng=$lng";
    return url;
  }

  static String categoryFilters({required String categorySlug}) =>
      "$baseUrl/web/homepage/category/filters?category_slug=$categorySlug";

  static String searchGroceryProducts({
    required String query,
    required double lat,
    required double lng,
    int? page,
    int? limit,
    String? categorySlug,
    String? subCategoryUuid,
  }) {
    String url =
        "$baseUrl/web/grocery-products/search?search=${Uri.encodeQueryComponent(query)}&page=${page ?? 1}&limit=${limit ?? 10}&lat=$lat&lng=$lng";
    if (categorySlug != null && categorySlug.isNotEmpty) {
      url += "&category_slug=$categorySlug";
    }
    if (subCategoryUuid != null && subCategoryUuid.isNotEmpty) {
      url += "&sub_category_uuid=$subCategoryUuid";
    }
    return url;
  }

  static String productDetails({
    required String slug,
    required double lat,
    required double lng,
  }) => "$baseUrl/web/product/details?slug=$slug&lat=$lat&lng=$lng";

  static String addressList = "$baseUrl/web/address/list";

  static String addAddress = "$baseUrl/web/address/add";

  static String updateAddress(String uuId) =>
      "$baseUrl/web/address/update?uu_id=$uuId";

  static String deleteAddress(String uuId) =>
      "$baseUrl/web/address/delete?uu_id=$uuId";

  // Cart Endpoints
  static String addToCart = "$baseUrl/web/cart/add";
  static String cartList = "$baseUrl/web/cart/list";
  static String updateCart = "$baseUrl/web/cart/update";
  static String clearCart = "$baseUrl/web/cart/clear";
  static String validateAddress = "$baseUrl/web/cart/validate_address";
  static String removeCartItem(int cartItemId) =>
      "$baseUrl/web/cart/remove/$cartItemId";
  static String calculateTotals = "$baseUrl/web/vendor/orders/calculate-totals";

  // Coupon Endpoints
  static String availableCoupons = "$baseUrl/web/cart/available-coupons";
  static String applyCoupon = "$baseUrl/web/cart/apply-coupon";
  static String removeCoupon = "$baseUrl/web/cart/remove-coupon";
  static String validateCoupon(String code) =>
      "$baseUrl/web/cart/validate?code=$code";

  // Checkout Endpoints
  static String slotsAvailable = "$baseUrl/web/orders/slots/available";
  static String orderSettingsList = "$baseUrl/web/order_settings/list";
  static String placeOrder = "$baseUrl/web/orders/place";

  // Order Endpoints
  static String ordersList({int? page, int? limit}) {
    if (page != null || limit != null) {
      return "$baseUrl/web/orders/list?page=${page ?? 1}&limit=${limit ?? 10}";
    }
    return "$baseUrl/web/orders/list";
  }

  static String orderDetails(String uuId) =>
      "$baseUrl/web/orders/detail?uu_id=$uuId";
  static String cancelOrder = "$baseUrl/web/orders/cancel";

  // Rating Endpoints
  static String productRatings = "$baseUrl/web/ratings/product";
  static String deliveryRating = "$baseUrl/web/ratings/delivery";
  static String orderRating = "$baseUrl/web/ratings/order";
  static String submitOrderRating = "$baseUrl/web/ratings/order";
  static String fetchOrderRatings(String orderUuId) =>
      "$baseUrl/web/ratings/order?order_uu_id=$orderUuId";

  // Food Order Endpoints
  static String foodAvailableCoupons(String vendorUuid) =>
      "$baseUrl/web/vendor/orders/available-coupons?vendor_uu_id=$vendorUuid";
  static String foodPlaceOrder = "$baseUrl/web/vendor/orders/place";
  static String foodOrdersList({int? page, int? limit}) {
    if (page != null || limit != null) {
      return "$baseUrl/web/vendor/orders/list?page=${page ?? 1}&limit=${limit ?? 10}";
    }
    return "$baseUrl/web/vendor/orders/list";
  }

  static String foodOrderDetails(String uuId) =>
      "$baseUrl/web/vendor/orders/detail?uu_id=$uuId";
  static String foodCancelOrder = "$baseUrl/web/vendor/orders/cancel";
  static String foodCalculateTotals =
      "$baseUrl/web/vendor/orders/calculate-totals";

  // Food Rating Endpoints
  static String foodVendorRating = "$baseUrl/web/vendor/ratings/vendor";
  static String foodItemRatings = "$baseUrl/web/vendor/ratings/items";
  static String foodDeliveryRating = "$baseUrl/web/vendor/ratings/delivery";
  static String fetchFoodOrderRatings(String orderUuId) =>
      "$baseUrl/web/vendor/ratings/order?order_uu_id=$orderUuId";

  // Wishlist Endpoints
  static String toggleWishlist(int? productId, {int? productVariantId}) {
    if (productVariantId != null && productVariantId > 0) {
      return "$baseUrl/web/favourites/toggle?product_variant_id=$productVariantId";
    }
    return "$baseUrl/web/favourites/toggle?product_id=${productId ?? 0}";
  }

  static String getWishlist({double? lat, double? lng, int? page, int? limit}) {
    String url = "$baseUrl/web/favourites/list";
    final List<String> params = [];
    if (lat != null && lng != null) params.add("lat=$lat&lng=$lng");
    if (page != null) params.add("page=$page");
    if (limit != null) params.add("limit=$limit");
    if (params.isNotEmpty) {
      url += "?${params.join('&')}";
    }
    return url;
  }

  // Profile Endpoints
  static String profileList = "$baseUrl/web/profile/list";
  static String getProfile = "$baseUrl/web/profile/list";
  static String updateProfile = "$baseUrl/web/profile/update";
  static String deleteAccount = "$baseUrl/web/profile/delete";

  // Wallet Endpoints
  static String walletSummary = "$baseUrl/web/wallet/summary";
  static String walletTransactions(int page, int limit) =>
      "$baseUrl/web/wallet/list?page=$page&limit=$limit";
  static String applyWallet = "$baseUrl/web/wallet/apply";
  static String removeWallet = "$baseUrl/web/wallet/remove";

  // Vendors Endpoints
  static String webVendorsList({
    required int limit,
    required int page,
    required int vendorId,
    required double lat,
    required double lng,
    String? sortBy,
    String? foodType,
  }) {
    String url =
        "$baseUrl/web/web_vendors/list?lat=$lat&lng=$lng&vendor_id=$vendorId&limit=$limit&page=$page";
    if (sortBy != null && sortBy.isNotEmpty) {
      url += "&sort_by=$sortBy";
    }
    if (foodType != null && foodType.isNotEmpty) {
      url += "&food_type=$foodType";
    }
    return url;
  }

  static String searchWebVendors({
    required int page,
    required int limit,
    required String query,
    double? lat,
    double? lng,
  }) {
    String url =
        "$baseUrl/web/web_vendors/list?page=$page&limit=$limit&q=${Uri.encodeComponent(query)}";
    if (lat != null && lng != null) {
      url += "&lat=$lat&lng=$lng";
    }
    return url;
  }

  static String foodSearch({
    required String query,
    required double lat,
    required double lng,
    int page = 1,
    int limit = 10,
    int itemLimit = 10,
  }) {
    return "$baseUrl/web/food-search/search"
        "?search=${Uri.encodeQueryComponent(query)}"
        "&lat=$lat"
        "&lng=$lng"
        "&page=$page"
        "&limit=$limit"
        "&item_limit=$itemLimit";
  }

  static String webVendorDetails({
    required int vendorId,
    required double lat,
    required double lng,
    String? sortBy,
  }) {
    String url =
        "$baseUrl/web/web_vendors/details?vendor_id=$vendorId&lat=$lat&lng=$lng";
    if (sortBy != null && sortBy.isNotEmpty) {
      url += "&sort_by=$sortBy";
    }
    return url;
  }

  static String webVendorFilters({required int vendorId}) =>
      "$baseUrl/web/web_vendors/filters?vendor_id=$vendorId";

  static String webVendorItemDetails(
    int vendorItemId, {
    required double lat,
    required double lng,
  }) =>
      "$baseUrl/web/web_vendors/item-details?vendor_item_id=$vendorItemId&lat=$lat&lng=$lng";

  // Entity Vendors Endpoints
  static String vendorEntityCategoryList({
    required String entityCategoryUuid,
    required double lat,
    required double lng,
    String? sortBy,
    String? foodType,
  }) {
    String url =
        "$baseUrl/web/vendor_entitycategory/list?entity_category_uuid=$entityCategoryUuid&lat=$lat&lng=$lng";
    if (sortBy != null && sortBy.isNotEmpty) {
      url += "&sort_by=$sortBy";
    }
    if (foodType != null && foodType.isNotEmpty) {
      url += "&food_type=$foodType";
    }
    return url;
  }

  static String vendorEntityCategoryFilters =
      "$baseUrl/web/vendor_entitycategory/filters";

  static String vendorEntityCategoryCategoriesList =
      "$baseUrl/web/vendor_entitycategory/categories/list";

  static String entityCategoriesList({int page = 1, int limit = 10}) =>
      "$baseUrl/web/entity_categories/list?page=$page&limit=$limit";

  static String groceryCategories({
    required int page,
    required int limit,
    String? mainCategorySlug,
  }) {
    String url = "$baseUrl/web/categories/list?page=$page&limit=$limit";
    if (mainCategorySlug != null && mainCategorySlug.isNotEmpty) {
      url += "&main_category_slug=$mainCategorySlug";
    }
    return url;
  }

  static String privacyPolicy = "$baseUrl/web/sitecms/privacypolicy/list";
  static String refundPolicy = "$baseUrl/web/sitecms/refund/list";
  static String termsAndConditions = "$baseUrl/web/sitecms/terms/list";
  static String helpAndSupport = "$baseUrl/web/sitecms/help/list";
  static String supportCategories({bool isOrderRelated = true}) =>
      "$baseUrl/web/support/categories?is_order_related=$isOrderRelated";
  static String supportTickets = "$baseUrl/web/support/tickets";
  static String supportTicketsList({int page = 1, int limit = 10}) =>
      "$baseUrl/web/support/tickets?page=$page&limit=$limit";
  static String supportTicketDetails(String ticketNumber) =>
      "$baseUrl/web/support/tickets/$ticketNumber";
  static String supportTicketReply(String ticketNumber) =>
      "$baseUrl/web/support/tickets/$ticketNumber/reply";
  static String supportTicketReopen(String ticketNumber) =>
      "$baseUrl/web/support/tickets/$ticketNumber/reopen";
  static String supportTicketClose(String ticketNumber) =>
      "$baseUrl/web/support/tickets/$ticketNumber/close";

  static String appVersion = "$baseUrl/web/sitecms/app-version";

  // ── Google Places API ─────────────────────────────────────────────────────
  /// Key is the same one registered in AndroidManifest.xml / AppDelegate.swift.
  static const String googlePlacesApiKey =
      'AIzaSyCZw4DVNyJwP85ZeDG1y_x8DLQ7bF8J0EU';

  static String placesAutocomplete(String input) =>
      'https://maps.googleapis.com/maps/api/place/autocomplete/json'
      '?input=${Uri.encodeQueryComponent(input)}'
      '&key=$googlePlacesApiKey'
      '&components=country:in'
      '&language=en';

  static String placeDetails(String placeId) =>
      'https://maps.googleapis.com/maps/api/place/details/json'
      '?place_id=$placeId'
      '&fields=geometry,name,formatted_address'
      '&key=$googlePlacesApiKey';
}

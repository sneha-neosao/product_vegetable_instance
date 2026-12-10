abstract class FoodItemSearchEvent {
  const FoodItemSearchEvent();
}

class PerformFoodItemSearchEvent extends FoodItemSearchEvent {
  final String query;
  final double lat;
  final double lng;
  final int page;
  final int limit;
  final int itemLimit;

  const PerformFoodItemSearchEvent({
    required this.query,
    required this.lat,
    required this.lng,
    this.page = 1,
    this.limit = 10,
    this.itemLimit = 10,
  });
}

class LoadMoreFoodItemSearchEvent extends FoodItemSearchEvent {
  final double lat;
  final double lng;

  const LoadMoreFoodItemSearchEvent({
    required this.lat,
    required this.lng,
  });
}

class ClearFoodItemSearchEvent extends FoodItemSearchEvent {
  const ClearFoodItemSearchEvent();
}

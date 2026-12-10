abstract class FoodSearchEvent {
  const FoodSearchEvent();
}

class FoodSearchQueryChangedEvent extends FoodSearchEvent {
  final String query;
  final double? lat;
  final double? lng;

  const FoodSearchQueryChangedEvent({
    required this.query,
    this.lat,
    this.lng,
  });
}

class FoodSearchLoadMoreEvent extends FoodSearchEvent {
  final double? lat;
  final double? lng;

  const FoodSearchLoadMoreEvent({this.lat, this.lng});
}

class FoodSearchClearEvent extends FoodSearchEvent {
  const FoodSearchClearEvent();
}

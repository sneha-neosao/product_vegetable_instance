abstract class HomeTagProductsEvent {
  const HomeTagProductsEvent();
}

class FetchHomeTagProductsEvent extends HomeTagProductsEvent {
  final double lat;
  final double lng;

  const FetchHomeTagProductsEvent({required this.lat, required this.lng});
}

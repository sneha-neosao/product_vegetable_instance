abstract class SlidersEvent {
  const SlidersEvent();
}

class FetchSlidersEvent extends SlidersEvent {
  final int page;
  final int limit;

  const FetchSlidersEvent({this.page = 1, this.limit = 10});
}

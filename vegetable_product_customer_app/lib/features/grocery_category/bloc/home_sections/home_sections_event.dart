import 'package:equatable/equatable.dart';

abstract class HomeSectionsEvent extends Equatable {
  const HomeSectionsEvent();

  @override
  List<Object?> get props => [];
}

class FetchHomeSectionsEvent extends HomeSectionsEvent {
  final String homeTabSlug;
  final int page;
  final int limit;
  final bool includeEmpty;
  final double? lat;
  final double? lng;
  final double? latitude;
  final double? longitude;

  const FetchHomeSectionsEvent({
    required this.homeTabSlug,
    this.page = 1,
    this.limit = 10,
    this.includeEmpty = false,
    this.lat,
    this.lng,
    this.latitude,
    this.longitude,
  });

  @override
  List<Object?> get props => [
        homeTabSlug,
        page,
        limit,
        includeEmpty,
        lat,
        lng,
        latitude,
        longitude,
      ];
}

class LoadMoreHomeSectionsEvent extends HomeSectionsEvent {
  final String homeTabSlug;
  final double? lat;
  final double? lng;
  final double? latitude;
  final double? longitude;

  const LoadMoreHomeSectionsEvent({
    required this.homeTabSlug,
    this.lat,
    this.lng,
    this.latitude,
    this.longitude,
  });

  @override
  List<Object?> get props => [homeTabSlug, lat, lng, latitude, longitude];
}

class RefreshHomeSectionsEvent extends HomeSectionsEvent {
  final String homeTabSlug;
  final double? lat;
  final double? lng;
  final double? latitude;
  final double? longitude;

  const RefreshHomeSectionsEvent({
    required this.homeTabSlug,
    this.lat,
    this.lng,
    this.latitude,
    this.longitude,
  });

  @override
  List<Object?> get props => [homeTabSlug, lat, lng, latitude, longitude];
}

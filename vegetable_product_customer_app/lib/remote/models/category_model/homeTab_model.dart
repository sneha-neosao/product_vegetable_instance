import 'homePage_model.dart';

class HomeTab {
  final String slug;
  final String tabName;

  HomeTab({required this.slug, required this.tabName});

  factory HomeTab.fromJson(Map<String, dynamic> json) {
    return HomeTab(slug: json['slug'] ?? '', tabName: json['tabName'] ?? '');
  }
}

class HomeTabsResponse {
  final int status;
  final String message;
  final List<HomeTabModel> data;

  HomeTabsResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory HomeTabsResponse.fromJson(Map<String, dynamic> json) {
    return HomeTabsResponse(
      status: json['status'] ?? 0,
      message: json['message'] ?? '',
      data: json['data'] != null
          ? (json['data'] as List)
              .map((v) => HomeTabModel.fromJson(v as Map<String, dynamic>))
              .where((t) => t.isActive ?? true)
              .toList()
          : [],
    );
  }
}

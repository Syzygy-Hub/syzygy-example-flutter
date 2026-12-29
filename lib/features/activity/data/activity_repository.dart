import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../../../core/api_client.dart';

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.title,
    required this.createdAt,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
    id: json['id'] as String,
    title: json['title'] as String,
    createdAt: SyzygyTimestamp(
      DateTime.parse(json['created_at'] as String).millisecondsSinceEpoch,
    ),
  );

  final String id;
  final String title;
  final SyzygyTimestamp createdAt;
}

class ActivityRepository {
  const ActivityRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  /// One page, newest first, from `GET /items`. The first page is 1.
  Future<SyzygyPage<ActivityItem>> page(int number) => _api.get(
    '/items?page=$number&page_size=$pageSize',
    (json) => SyzygyPage(
      items: [
        for (final item in json['items'] as List<dynamic>)
          ActivityItem.fromJson(item as Map<String, dynamic>),
      ],
      totalCount: json['total'] as int,
      pageNumber: json['page'] as int,
      pageSize: json['page_size'] as int,
    ),
  );
}

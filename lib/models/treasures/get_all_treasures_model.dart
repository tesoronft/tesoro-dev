import 'dart:developer';

import 'package:tesoro_nft_app/models/treasures/treasure_get_model.dart';

class GetAllTreasuresModel {
  List<TreasureGetModel>? allTreasuresData;
  Pagination? pagination;

  /// Only sent for scope "collected": accrued estimated value of every
  /// collected treasure in the app.
  num? totalValue;
  GetAllTreasuresModel(
      {this.allTreasuresData, this.pagination, this.totalValue});
  factory GetAllTreasuresModel.fromJson(Map<String, dynamic> jsondata) {
    return GetAllTreasuresModel(
      totalValue: jsondata['totalValue'] as num?,
      // One malformed item (e.g. legacy data) is skipped and logged instead
      // of failing the whole page.
      allTreasuresData: (jsondata['treasures'] as List<dynamic>? ?? [])
          .map((data) {
            try {
              return TreasureGetModel.fromJson(data as Map<String, dynamic>);
            } catch (e) {
              log('Skipping treasure that failed to parse: $e | $data');
              return null;
            }
          })
          .whereType<TreasureGetModel>()
          .toList(),
      pagination: Pagination.fromJson(jsondata['pagination']),
    );
  }
}

class Pagination {
  int? page, limit, total, totalPages;
  Pagination({this.limit, this.page, this.total, this.totalPages});
  factory Pagination.fromJson(Map<String, dynamic> jsonData) {
    return Pagination(
        limit: jsonData['limit'],
        page: jsonData['page'],
        total: jsonData['total'],
        totalPages: jsonData['totalPages']);
  }
  @override
  String toString() {
    return '''
limit:$limit,page:$page,total:$total,totalPages:$totalPages,
''';
  }
}

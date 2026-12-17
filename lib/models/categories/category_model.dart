import 'package:tesoro_nft_app/models/treasures/get_all_treasures_model.dart';

class CategoryModelList {
  List<CategoryModel>? categoryModel;
  Pagination? pagination;
  CategoryModelList({this.categoryModel, this.pagination});
  factory CategoryModelList.fromJson(Map<String, dynamic> jsonData) {
    final dynamic categories =
        jsonData['categories'] ?? jsonData['data'] ?? jsonData['items'] ?? [];
    return CategoryModelList(
        categoryModel: (categories is List<dynamic> ? categories : <dynamic>[])
            .map((category) => CategoryModel.fromJson(category))
            .toList(),
        pagination: jsonData['pagination'] is Map<String, dynamic>
            ? Pagination.fromJson(jsonData['pagination'])
            : null);
  }
}

class ConditionsModelList {
  List<CategoryModel>? categoryModel;
  Pagination? pagination;
  ConditionsModelList({this.categoryModel, this.pagination});
  factory ConditionsModelList.fromJson(Map<String, dynamic> jsonData) {
    final dynamic conditions = jsonData['conditionss'] ??
        jsonData['conditions'] ??
        jsonData['data'] ??
        jsonData['items'] ??
        [];
    return ConditionsModelList(
        categoryModel: (conditions is List<dynamic> ? conditions : <dynamic>[])
            .map((category) => CategoryModel.fromJson(category))
            .toList(),
        pagination: jsonData['pagination'] is Map<String, dynamic>
            ? Pagination.fromJson(jsonData['pagination'])
            : null);
  }
}

class CategoryModel {
  String? id, user, name, description;
  CategoryModel({this.description, this.id, this.name, this.user});
  factory CategoryModel.fromJson(Map<String, dynamic> jsonData) {
    return CategoryModel(
      description: jsonData['description'],
      id: jsonData['_id'],
      name: jsonData['name'],
      user: jsonData['user'],
    );
  }
}

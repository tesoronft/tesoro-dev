import 'dart:convert';
import 'dart:developer';
import 'package:camera/camera.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as https;
import 'package:flutter/material.dart';
import 'package:tesoro_nft_app/enums/api_enums.dart';
import 'package:tesoro_nft_app/models/auth/auth_model.dart';
import 'package:tesoro_nft_app/models/categories/category_model.dart';
import 'package:tesoro_nft_app/models/content/get_content_info_model.dart';
import 'package:tesoro_nft_app/models/maps/markers_model.dart';
import 'package:tesoro_nft_app/models/tips/give_tips_model.dart';
import 'package:tesoro_nft_app/models/tips/received_tips_model.dart';
import 'package:tesoro_nft_app/models/treasures/get_all_treasures_model.dart';
import 'package:tesoro_nft_app/models/treasures/get_posted_treasure_model.dart';
import 'package:tesoro_nft_app/models/treasures/treasure_get_model.dart';
import 'package:tesoro_nft_app/models/user/user_profile.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:http_parser/http_parser.dart';
import '../models/tips/sended_tips_model.dart';
import '../models/treasures/treasure_post_model.dart';

class ApiProvider with ChangeNotifier {
  final String baseUrl = 'https://api.tesoroapp.io/api';
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool _isMarkerLoaded = false;
  bool get isMarkerLoaded => _isMarkerLoaded;
  bool _isTreasureLoading = false;
  bool get getIsTreasureLoading => _isTreasureLoading;
  String _responseTxt = '';
  String get responseTxt => _responseTxt;
  GetAllTreasuresModel? _getAllTreasuresModel, _getUserTreasureModel;
  GetAllTreasuresModel? get getAllTreasureModel => _getAllTreasuresModel;
  GetAllTreasuresModel? get getUserTreasureModel => _getUserTreasureModel;
  TreasureGetModel? _treasureGetModel;
  TreasureGetModel? get treasureGetModel => _treasureGetModel;
  GetContentInfoModel? _contentInfoModel;
  GetContentInfoModel? get contentInfoModel => _contentInfoModel;
  ContentInfo? _contentInfo;
  ContentInfo? get contentInfo => _contentInfo;
  AuthModel? _authModel;
  AuthModel? get authModel => _authModel;
  UserProfile? _userProfile;
  UserProfile? get userProfile => _userProfile;
  CategoryModelList? _categoryModelList;
  CategoryModelList? get categoryModelList => _categoryModelList;
  ConditionsModelList? _conditionsList;
  ConditionsModelList? get conditionsList => _conditionsList;
  GetAllCollectedTreasure? _allCollectedTreasure;
  GetAllCollectedTreasure? get allCollectedTreasure => _allCollectedTreasure;
  ReceivedTipsResponse? _receivedTipsModel, _treasureAmountsModel;
  SendedTipsResponse? _giveTipsModel;
  SendedTipsResponse? get givenTipsModel => _giveTipsModel;
  ReceivedTipsResponse? get receivedTipsModel => _receivedTipsModel;
  ReceivedTipsResponse? get treasureAmountsModel => _treasureAmountsModel;
  AllMarkers? _allMarkers;
  AllMarkers? get allMarkers => _allMarkers;

  ApiProvider() {
    log('🟠 [API] ApiProvider constructor called');
  }

  @override
  void dispose() {
    log('🟠 [API] ApiProvider dispose() called');
    _getAllTreasuresModel = null;
    _getUserTreasureModel = null;
    _treasureGetModel = null;
    _contentInfoModel = null;
    _contentInfo = null;
    _authModel = null;
    _userProfile = null;
    _categoryModelList = null;
    _conditionsList = null;
    _allCollectedTreasure = null;
    _receivedTipsModel = null;
    _treasureAmountsModel = null;
    _giveTipsModel = null;
    _allMarkers = null;
    super.dispose();
  }

  Future<ApiEnums> createAccount(
      String userName, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(Uri.parse('$baseUrl/auth/signup'),
          body: {"name": userName, "email": email, "password": password});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        debugPrint(response.body);
        _authModel = AuthModel.fromJson(json['data']);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        debugPrint(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      debugPrint(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> googleSignin(String token) async {
    _isLoading = true;
    log('login started');
    notifyListeners();
    try {
      final response = await https.post(
        Uri.parse('$baseUrl/auth/google'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({"token": token}), // Must be encoded to JSON string
      );

      log(response.statusCode.toString());

      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body);
        _authModel = AuthModel.fromJson(json['data']);
        _responseTxt = 'Successfully Signed In with Google';
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        // Avoid calling jsonDecode on error bodies to prevent the FormatException (HTML 502)
        log('Error response: ${response.statusCode} - ${response.reasonPhrase}');
        _responseTxt = 'Failed to Sign In with Google (${response.statusCode})';
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> confirmEmail(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
          Uri.parse('$baseUrl/auth/forgot-password'),
          body: {"email": email});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> verifyOtp(String email, String otp) async {
    try {
      final response = await https.post(Uri.parse('$baseUrl/auth/verify-otp'),
          body: {"email": email, "otp": otp});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<String> getImageUrl(
      XFile image, String folderName, String token) async {
    _isLoading = true;
    notifyListeners();

    try {
      var request = https.MultipartRequest(
          'POST', Uri.parse('$baseUrl/upload/image/update'));

      request.headers.addAll({"Authorization": "Bearer $token"});

      request.fields['folder'] = folderName;

      request.files.add(await https.MultipartFile.fromPath(
        'image',
        image.path,
        contentType: MediaType('image', 'jpeg'),
      ));

      var streamedResponse = await request.send();
      var response = await https.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        _responseTxt = 'Image Uploaded';
        _isLoading = false;
        notifyListeners();
        return json['data']['url'];
      } else {
        // The error you saw will now be caught here if it still fails
        log("Error Response: ${response.body}");
        final json = jsonDecode(response.body);
        _responseTxt = json['details']?['message'] ?? 'Upload failed';
        _isLoading = false;
        notifyListeners();
        return '';
      }
    } catch (e) {
      log("Catch Error: $e");
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return '';
    }
  }

  Future<List<String>> getImageUrls(
      List<XFile> images, String folderName, String token) async {
    _isLoading = true;
    notifyListeners();

    try {
      var request =
          https.MultipartRequest('POST', Uri.parse('$baseUrl/upload/images'));

      request.headers.addAll({"Authorization": "Bearer $token"});

      request.fields['folder'] = folderName;

      for (var image in images) {
        request.files.add(await https.MultipartFile.fromPath(
          'images',
          image.path,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      var streamedResponse = await request.send();
      var response = await https.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['message'] ?? 'Images Uploaded';
        _isLoading = false;
        notifyListeners();
        return json['data']['urls'].cast<String>();
      } else {
        log("Error Response: ${response.body}");
        final json = jsonDecode(response.body);
        _responseTxt = json['details']?['message'] ?? 'Upload failed';
        _isLoading = false;
        notifyListeners();
        return [];
      }
    } catch (e) {
      log("Catch Error: $e");
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return [];
    }
  }

  Future<ApiEnums> deleteAccount(String password, String userId) async {
    try {
      final response = await https.post(Uri.parse('$baseUrl/auth/users/delete'),
          body: {"password": password, "userId": userId});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> resetPassword(String email, String newPassword) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
          Uri.parse('$baseUrl/auth/reset-password'),
          body: {"email": email, "newPassword": newPassword});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> signInUser(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(Uri.parse('$baseUrl/auth/login'),
          body: {"email": email, "password": password});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _authModel = AuthModel.fromJson(json['data']);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<String> forgotPassword(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https
          .post(Uri.parse('$baseUrl/auth/password'), body: {"email": email});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(json);
        _isLoading = false;
        notifyListeners();
        return json;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  Future<ApiEnums> getUserData(String token) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response =
          await https.post(Uri.parse('$baseUrl/users/me'), headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      });

      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _userProfile = UserProfile.fromJson(json);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> updateUserData(
      String token,
      String? email,
      String? name,
      String? profileImage,
      String? newPassword,
      String? oldPassword,
      String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response =
          await https.post(Uri.parse('$baseUrl/users/update'), body: {
        "userId": uid,
        "name": name,
        "currentPassword": oldPassword,
        "newPassword": newPassword,
        "profileImage": profileImage,
      }, headers: {
        'Authorization': 'Bearer $token',
      });
      if (response.statusCode == 201) {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<dynamic> getRefreshToken(String oldToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(Uri.parse('$baseUrl/auth/refresh'),
          body: {"refreshToken": oldToken});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);

        log(response.body);
        _isLoading = false;
        notifyListeners();
        return json;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  Future<String> getCategories(String accessToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
        headers: {
          "Content-Type": "application/json",
          'Authorization': 'Bearer $accessToken',
        },
        Uri.parse('$baseUrl/categories/all?page=1&limit=100'),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _categoryModelList = CategoryModelList.fromJson(json);
        // _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return 'Category Fetched';
      } else {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  Future<String> getConditions(String accessToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
        headers: {
          "Content-Type": "application/json",
          'Authorization': 'Bearer $accessToken',
        },
        Uri.parse('$baseUrl/conditions/all?page=1&limit=15'),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _conditionsList = ConditionsModelList.fromJson(json);

        _isLoading = false;
        notifyListeners();
        return 'Conditions Fetched';
      } else {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  // Treasure Section
  Future<ApiEnums> createTreasure(
      TreasurePostModel treaSurePostModel, String accessToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(Uri.parse('$baseUrl/treasures/create'),
          headers: {
            "Content-Type": "application/json",
            'Authorization': 'Bearer $accessToken',
          },
          body: jsonEncode({
            "title": treaSurePostModel.title,
            "location": {
              "address": treaSurePostModel.location?.address,
              "lat": treaSurePostModel.location?.coordinates![1],
              "lng": treaSurePostModel.location?.coordinates![0],
              "placeId": "ChIJd_Y0eVIvkIARuQyDN0F1LBA"
            },
            "photos": treaSurePostModel.photos,
            "price": treaSurePostModel.price,
            "category": treaSurePostModel.category,
            "condition": treaSurePostModel.condition,
            "brand": treaSurePostModel.brand,
            "itemModel": treaSurePostModel.itemModel,
            "description": treaSurePostModel.description,
          }));
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else if (response.statusCode == 401) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      } else {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['details']['message'][0];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> getTreasureData(
      String treasureId, String accessToken) async {
    _isTreasureLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
          Uri.parse(
            '$baseUrl/treasures/detail',
          ),
          body: {"treasureId": treasureId});
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = 'Treasure Fetched Successfully';
        _treasureGetModel = TreasureGetModel.fromJson(json);
        _isTreasureLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _responseTxt = json['details']['message'];
        _isTreasureLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isTreasureLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  /// Error from the last getAllTreasuresData call, or null if it succeeded.
  String? _treasuresListError;
  String? get treasuresListError => _treasuresListError;

  /// Server message from an error response, with the status code.
  String _errorMessage(https.Response response) {
    try {
      final body = jsonDecode(response.body);
      final message =
          body is Map ? (body['message'] ?? body['details']?['message']) : null;
      final text = message is List ? message.join(', ') : message?.toString();
      if (text != null && text.isNotEmpty) {
        return '$text (${response.statusCode})';
      }
    } catch (_) {}
    return 'Could not load treasures (${response.statusCode}).';
  }

  Future<String> getAllTreasuresData(
    int page,
    int limit,
    String treasureScope,
    String token, {
    double? longitude,
    double? latitude,
    int? distanceMiles,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      // Radius search only when all three are known; the backend treats
      // distance as miles.
      final useRadius =
          longitude != null && latitude != null && distanceMiles != null;
      final uri = Uri.parse('$baseUrl/treasures/all').replace(
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
          'scope': treasureScope,
          if (useRadius) ...{
            'longitude': '$longitude',
            'latitude': '$latitude',
            'distance': '$distanceMiles',
          },
        },
      );

      final response = await https.post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        final fetchedModel = GetAllTreasuresModel.fromJson(json);
        // Feed / map lists only show live items. "mine" keeps collected ones
        // so the posted-items screen can still show their Collected badge,
        // and "collected" is the app-wide list of collected items.
        if (treasureScope != 'mine' && treasureScope != 'collected') {
          fetchedModel.allTreasuresData?.removeWhere((treasure) {
            final collectedAt = treasure.collectedAt?.trim() ?? '';
            final collectedById = treasure.collectedBy?.id?.trim() ?? '';
            final collectedByName = treasure.collectedBy?.name?.trim() ?? '';
            return collectedAt.isNotEmpty ||
                collectedById.isNotEmpty ||
                collectedByName.isNotEmpty;
          });
        }
        _getAllTreasuresModel = fetchedModel;
        _treasuresListError = null;
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      } else {
        log('getAllTreasuresData($treasureScope) failed: '
            '${response.statusCode} ${response.body}');
        _treasuresListError = _errorMessage(response);
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      }
    } catch (e) {
      log('getAllTreasuresData($treasureScope) error: $e');
      _treasuresListError = 'Could not load treasures. Check your connection.';
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  Future<String> getPostedTreasuresData(
    int page,
    int limit,
    String token,
    String uid,
  ) async {
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse('$baseUrl/treasures/collected/user').replace(
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
        },
      );

      final response = await https.post(uri, headers: {
        'Authorization': 'Bearer $token',
      }, body: {
        'userId': uid
      });

      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _getUserTreasureModel = GetAllTreasuresModel.fromJson(json);
        _isLoading = false;
        notifyListeners();
        return json;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return response.reasonPhrase ?? response.statusCode.toString();
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  Future<ApiEnums> updateTreasure(
      String accessToken,
      TreasurePostModel treasurePostModel,
      TreasureGetModel treasureGetModel) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
        Uri.parse('$baseUrl/treasures/update'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          "treasureId": treasureGetModel.productId,
          "title": treasurePostModel.title,
          "price": treasurePostModel.price,
          "location": {
            "address": treasureGetModel.location?.address,
            "lat": treasureGetModel.location?.coordinates?[1],
            "lng": treasureGetModel.location?.coordinates?[0],
            "placeId": "ChIJd_Y0eVIvkIARuQyDN0F1LBA"
          },
          "photos": treasureGetModel.photos,
          "brand": treasurePostModel.brand,
          "condition": treasurePostModel.condition,
          "category": treasurePostModel.category,
          "itemModel": treasurePostModel.itemModel,
          "description": treasurePostModel.description,
        }),
      );

      if (response.statusCode == 201) {
        final jsonData = jsonDecode(response.body);
        log(response.body);
        _responseTxt = jsonData["message"] ?? 'Treasure Updated';
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        _responseTxt = response.reasonPhrase ??
            'Treasure update failed. Please try again.';
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> deleteTreasure(String treasureId, String accessToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response =
          await https.post(Uri.parse('$baseUrl/treasures/delete'), headers: {
        'Authorization': 'Bearer $accessToken',
      }, body: {
        "treasureId": treasureId
      });
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = 'Treasure Removed Successfully';
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final json = jsonDecode(response.body);
        _isLoading = false;
        _responseTxt = json['details']['message'];
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> getTreasureCollectedByUser(
    int page,
    String token,
    String uid, {
    int limit = 5,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse('$baseUrl/treasures/collected/user').replace(
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
        },
      );

      final response = await https.post(
        uri,
        body: {
          'userId': uid,
        },
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _allCollectedTreasure = GetAllCollectedTreasure.fromJson(json);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> collectTreasure(
    String token,
    String uid,
    treasureId,
  ) async {
    _isLoading = true;
    notifyListeners();
    try {
      final uri = Uri.parse('$baseUrl/treasures/collect');

      final response = await https.post(
        uri,
        body: {
          'userId': uid,
          'treasureId': treasureId,
        },
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        _responseTxt = 'Treasure collection failed. Please try again.';
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      _responseTxt = e.toString();
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  // Tips
  Future<ApiEnums> createTips(
      GiveTipsModel tipsModel, String accessToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response =
          await https.post(Uri.parse('$baseUrl/tips/create'), headers: {
        'Authorization': 'Bearer $accessToken',
      }, body: {
        "givenUser": tipsModel.senderId,
        "receivedUser": tipsModel.receiverId,
        "treasure": tipsModel.treasureId,
        "amount": tipsModel.amount.toString(),
      });
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _responseTxt = 'Tips sending failed. Please try again.';
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> receivedTipdData(
      String uid, String accessToken, int page) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
          Uri.parse('$baseUrl/tips/received?page=$page&limit=5'),
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
          body: {
            "userId": uid
          });
      if (response.statusCode == 201) {
        final jsonData = jsonDecode(response.body);
        log(response.body);
        _receivedTipsModel = ReceivedTipsResponse.fromJson(jsonData);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> givenTipsData(
      String uid, String accessToken, int page) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https
          .post(Uri.parse('$baseUrl/tips/given?page=$page&limit=5'), headers: {
        'Authorization': 'Bearer $accessToken',
      }, body: {
        "userId": uid
      });
      if (response.statusCode == 201) {
        final jsonData = jsonDecode(response.body);
        log(response.body);

        _giveTipsModel = SendedTipsResponse.fromJson(jsonData);

        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } on HttpResponseError catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  // Amount Received through treasure collection
  Future<ApiEnums> storeTreasureAmount(String receiverId, String senderId,
      String treasureId, String amount, String accessToken) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https
          .post(Uri.parse('$baseUrl/treasure-collects/create'), headers: {
        'Authorization': 'Bearer $accessToken',
      }, body: {
        "givenUser": senderId,
        "receivedUser": receiverId,
        "treasure": treasureId,
        "amount": amount,
      });
      if (response.statusCode == 201) {
        final json = jsonDecode(response.body);
        log(response.body);
        _responseTxt = json['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _responseTxt = 'Treasure amount not stored. Please try again.';
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _responseTxt = e.toString();
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> getTreasuresAmounts(
      String uid, String accessToken, int page) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await https.post(
          Uri.parse('$baseUrl/treasure-collects/received?page=$page&limit=5'),
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
          body: {
            "userId": uid
          });
      if (response.statusCode == 201) {
        final jsonData = jsonDecode(response.body);
        log(response.body);
        _treasureAmountsModel = ReceivedTipsResponse.fromJson(jsonData);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  // settings
  Future<ApiEnums> getAppUrls(String accessToken) async {
    try {
      final response = await https
          .post(Uri.parse('$baseUrl/contents/all?page=1&limit=15'), headers: {
        'Authorization': 'Bearer $accessToken',
      });
      if (response.statusCode == 201) {
        log(response.body);
        final jsonData = jsonDecode(response.body);
        _contentInfoModel = GetContentInfoModel.fromJson(jsonData);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> getAppContent(String accessToken, String contentId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response =
          await https.post(Uri.parse('$baseUrl/contents/detail'), body: {
        "contentId": contentId
      }, headers: {
        'Authorization': 'Bearer $accessToken',
      });
      if (response.statusCode == 201) {
        log(response.body);
        final jsonData = jsonDecode(response.body);
        _contentInfo = ContentInfo.fromJson(jsonData);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  /// Removes a treasure from the map markers and the feed right away (after
  /// it is collected or reported as gone), before the next server refresh.
  void removeTreasureLocally(String treasureId) {
    if (treasureId.isEmpty) return;
    _allMarkers?.markersModel?.removeWhere((m) => m.id == treasureId);
    _getAllTreasuresModel?.allTreasuresData
        ?.removeWhere((t) => t.productId == treasureId);
    notifyListeners();
  }

  /// [silent] refreshes skip the full-screen loader; used by the periodic
  /// live-map refresh so the map does not flash every few seconds.
  Future<ApiEnums> getMarkers(String accessToken, int page, double longitude,
      double latitude, int distance,
      {bool silent = false}) async {
    log('🟠 [API] getMarkers() called - page=$page, long=$longitude, lat=$latitude, distance=$distance, silent=$silent');
    if (!silent) {
      _isMarkerLoaded = true;
      notifyListeners();
    }
    try {
      final uri = Uri.parse('$baseUrl/treasures/markers').replace(
        queryParameters: {
          'page': '$page',
          'limit': '200',
          'longitude': longitude.toString(),
          'latitude': latitude.toString(),
          'distance': distance.toString(),
        },
      );
      log('🟠 [API] getMarkers() API request started');

      final response = await https.post(
        uri,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 201) {
        log(response.body);
        final jsonData = jsonDecode(response.body);

        _allMarkers = AllMarkers.fromJson(jsonData);
        log(_allMarkers.toString());
        _isMarkerLoaded = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        _isMarkerLoaded = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      log(e.toString());
      _isMarkerLoaded = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }

  Future<ApiEnums> createRating(
      String userId, String treasureId, String accessToken, int rating) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response =
          await https.post(Uri.parse('$baseUrl/ratings/create'), headers: {
        'Authorization': 'Bearer $accessToken',
      }, body: {
        'userId': userId,
        'treasureId': treasureId,
        'rate': rating.toString()
      });
      if (response.statusCode == 201) {
        log(response.body);
        final jsonData = jsonDecode(response.body);
        _responseTxt = jsonData['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.success;
      } else {
        log(response.body);
        final jsonData = jsonDecode(response.body);
        _responseTxt = jsonData['details']['message'];
        _isLoading = false;
        notifyListeners();
        return ApiEnums.failed;
      }
    } catch (e) {
      _responseTxt = e.toString();
      log(e.toString());
      _isLoading = false;
      notifyListeners();
      return ApiEnums.failed;
    }
  }
}

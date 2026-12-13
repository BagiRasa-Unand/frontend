import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/network/api_config.dart';
import 'food_listing.dart';

class DonationApiService {
  DonationApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<FoodListing>?> getDonations({
    String? categoryId,
    String? pickupPointId,
    bool? isHalal,
    bool? isUrgent,
    String? search,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (categoryId != null) queryParams['categoryId'] = categoryId;
      if (pickupPointId != null) queryParams['pickupPointId'] = pickupPointId;
      if (isHalal != null) queryParams['isHalal'] = isHalal.toString();
      if (isUrgent != null) queryParams['isUrgent'] = isUrgent.toString();
      if (search != null && search.isNotEmpty) queryParams['search'] = search;

      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/donations',
      ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

      debugPrint('📡 [FE ➔ BE] Memuat daftar donasi dari: $uri');
      final res = await _client
          .get(uri, headers: ApiConfig.headers())
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded['data'] is List) {
          final list = decoded['data'] as List<dynamic>;
          final listings = list
              .map((item) => FoodListing.fromJson(item as Map<String, dynamic>))
              .toList();
          debugPrint(
            '✅ [BE ➔ FE] Sukses memuat ${listings.length} donasi makanan dari database backend.',
          );
          return listings;
        }
      } else {
        debugPrint(
          '⚠️ [BE Error] getDonations status ${res.statusCode}: ${res.body}',
        );
      }
    } catch (e) {
      debugPrint('⚠️ [Network Error] Gagal memuat donasi dari backend: $e');
    }
    return null;
  }

  Future<FoodListing?> createDonation(
    FoodListing listing, {
    String? imagePath,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/donations');
      debugPrint('🚀 [FE ➔ BE] Mengirim listing donasi baru ke: $uri...');

      int categoryId = 1;
      switch (listing.foodType) {
        case FoodType.makananBerat:
          categoryId = 1;
          break;
        case FoodType.camilan:
          categoryId = 2;
          break;
        case FoodType.lainnya:
          categoryId = 3;
          break;
        case FoodType.minuman:
          categoryId = 5;
          break;
      }

      final photo = await _photoMultipartFile(_normalizeImagePath(imagePath));

      if (photo != null) {
        final request = http.MultipartRequest('POST', uri)
          ..headers.addAll(ApiConfig.headers());
        request.fields['title'] = listing.name;
        request.fields['description'] = listing.description;
        request.fields['categoryId'] = categoryId.toString();
        request.fields['pickupPointId'] = listing.pickupPointId;
        request.fields['totalPortions'] = listing.quantityTotal.toString();
        request.fields['pickupStartAt'] = listing.createdAt
            .toUtc()
            .toIso8601String();
        request.fields['pickupEndAt'] = listing.expiresAt
            .toUtc()
            .toIso8601String();
        request.fields['expiresAt'] = listing.expiresAt
            .toUtc()
            .toIso8601String();
        request.fields['isHalal'] = 'true';
        request.files.add(photo);

        final streamed = await _client
            .send(request)
            .timeout(const Duration(seconds: 15));
        final res = await http.Response.fromStream(streamed);

        if (res.statusCode == 201 || res.statusCode == 200) {
          final decoded = jsonDecode(res.body);
          if (decoded['data'] != null) {
            debugPrint(
              '✅ [BE ➔ FE] Donasi + foto berhasil tersimpan di database & server backend!',
            );
            return FoodListing.fromJson(
              decoded['data'] as Map<String, dynamic>,
            );
          }
        } else {
          debugPrint(
            '⚠️ [BE Error] createDonation multipart status ${res.statusCode}: ${res.body}',
          );
        }
      } else {
        final res = await _client
            .post(
              uri,
              headers: ApiConfig.headers(json: true),
              body: jsonEncode(listing.toJson()),
            )
            .timeout(ApiConfig.timeout);

        if (res.statusCode == 201 || res.statusCode == 200) {
          final decoded = jsonDecode(res.body);
          if (decoded['data'] != null) {
            debugPrint(
              '✅ [BE ➔ FE] Donasi berhasil tersimpan di database backend!',
            );
            return FoodListing.fromJson(
              decoded['data'] as Map<String, dynamic>,
            );
          }
        } else {
          debugPrint(
            '⚠️ [BE Error] createDonation json status ${res.statusCode}: ${res.body}',
          );
        }
      }
    } catch (e) {
      debugPrint('⚠️ [Network Error] Gagal simpan donasi ke backend: $e');
    }
    return null;
  }

  Future<FoodListing?> updateDonation(FoodListing listing) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/donations/${listing.id}');
      final photo = await _photoMultipartFile(
        _normalizeImagePath(listing.photoPath),
      );
      final http.Response res;

      if (photo != null) {
        final request = http.MultipartRequest('PUT', uri)
          ..headers.addAll(ApiConfig.headers())
          ..fields.addAll(
            listing.toJson().map(
              (key, value) => MapEntry(key, value.toString()),
            ),
          )
          ..files.add(photo);
        final streamed = await _client
            .send(request)
            .timeout(const Duration(seconds: 45));
        res = await http.Response.fromStream(streamed)
            .timeout(const Duration(seconds: 45));
      } else {
        res = await _client
            .put(
              uri,
              headers: ApiConfig.headers(json: true),
              body: jsonEncode(listing.toJson()),
            )
            .timeout(ApiConfig.timeout);
      }

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded['data'] != null) {
          return FoodListing.fromJson(decoded['data'] as Map<String, dynamic>);
        }
      } else {
        debugPrint(
          '⚠️ [BE Error] updateDonation status ${res.statusCode}: ${res.body}',
        );
      }
    } catch (e) {
      debugPrint('⚠️ [Network Error] Gagal update donasi ke backend: $e');
    }
    return null;
  }

  String _normalizeImagePath(String? imagePath) {
    var cleanPath = imagePath ?? '';
    if (cleanPath.startsWith('file://')) {
      try {
        cleanPath = Uri.parse(cleanPath).toFilePath();
      } catch (_) {}
    }
    return cleanPath;
  }

  Future<http.MultipartFile?> _photoMultipartFile(String imagePath) async {
    if (imagePath.startsWith('data:image/')) {
      final separator = imagePath.indexOf(',');
      if (separator <= 0) return null;

      final header = imagePath.substring(0, separator).toLowerCase();
      final subType = header.contains('png')
          ? 'png'
          : header.contains('webp')
          ? 'webp'
          : 'jpeg';
      return http.MultipartFile.fromBytes(
        'photos',
        base64Decode(imagePath.substring(separator + 1)),
        filename: 'upload.$subType',
        contentType: MediaType('image', subType),
      );
    }

    final isLocalFile =
        imagePath.isNotEmpty &&
        !kIsWeb &&
        !imagePath.startsWith('http') &&
        !imagePath.startsWith('assets') &&
        File(imagePath).existsSync();
    if (!isLocalFile) return null;

    final extension = imagePath.split('.').last.toLowerCase();
    final subType = (extension == 'png' || extension == 'webp')
        ? extension
        : 'jpeg';
    return http.MultipartFile.fromPath(
      'photos',
      imagePath,
      contentType: MediaType('image', subType),
    );
  }

  Future<bool> cancelDonation(String id) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/donations/$id/cancel');
      final res = await _client
          .patch(uri, headers: ApiConfig.headers())
          .timeout(ApiConfig.timeout);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('⚠️ [Network Error] Gagal cancel donasi ke backend: $e');
      return false;
    }
  }

  Future<DonorStats?> getStats() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/donations/stats');
      final res = await _client
          .get(uri, headers: ApiConfig.headers())
          .timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final data = decoded['data'];
        if (data != null) {
          return DonorStats(
            totalSaved: data['totalSaved'] as int? ?? 0,
            totalListings: data['totalListings'] as int? ?? 0,
            expiredCount: data['expiredCount'] as int? ?? 0,
          );
        }
      }
    } catch (e) {
      debugPrint('⚠️ [Network Error] Gagal load stats dari backend: $e');
    }
    return null;
  }
}

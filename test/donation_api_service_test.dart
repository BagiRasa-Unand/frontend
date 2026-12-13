import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:first_project/features/donasi/data/donation_api_service.dart';
import 'package:first_project/features/donasi/data/food_listing.dart';
import 'package:http/http.dart' as http;

void main() {
  group('DonationApiService.updateDonation', () {
    test('uploads a replaced photo with the donation update', () async {
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() => directory.delete(recursive: true));
      final photo = File('${directory.path}${Platform.pathSeparator}new.jpg');
      await photo.writeAsBytes([1, 2, 3]);

      final client = _RecordingClient();
      final service = DonationApiService(client: client);
      final result = await service.updateDonation(_listing(photo.path));

      final request = client.request! as http.MultipartRequest;
      expect(request.method, 'PUT');
      expect(request.url.path, endsWith('/donations/donation-1'));
      expect(request.fields['title'], 'Makanan baru');
      expect(request.fields['description'], 'Deskripsi baru');
      expect(request.fields['totalPortions'], '4');
      expect(request.fields['expiresAt'], endsWith('Z'));
      expect(request.files, hasLength(1));
      expect(request.files.single.field, 'photos');
      expect(result?.photoPath, contains('/uploads/donations/updated.jpg'));
    });

    test('keeps the JSON update when the photo has not changed', () async {
      final client = _RecordingClient();
      final service = DonationApiService(client: client);

      await service.updateDonation(
        _listing('http://localhost:5000/uploads/donations/current.jpg'),
      );

      final request = client.request! as http.Request;
      expect(request.method, 'PUT');
      expect(jsonDecode(request.body)['title'], 'Makanan baru');
    });
  });

  test('sends a new donation deadline in UTC when uploading a photo', () async {
    final directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));
    final photo = File('${directory.path}${Platform.pathSeparator}new.jpg');
    await photo.writeAsBytes([1, 2, 3]);

    final client = _RecordingClient();
    final service = DonationApiService(client: client);
    final listing = _listing(photo.path);

    await service.createDonation(listing, imagePath: photo.path);

    final request = client.request! as http.MultipartRequest;
    expect(
      request.fields['pickupEndAt'],
      listing.expiresAt.toUtc().toIso8601String(),
    );
    expect(request.fields['expiresAt'], endsWith('Z'));
  });
}

FoodListing _listing(String photoPath) => FoodListing(
  id: 'donation-1',
  donorId: 'donor-1',
  donorName: 'Donatur',
  name: 'Makanan baru',
  foodType: FoodType.makananBerat,
  description: 'Deskripsi baru',
  quantityTotal: 4,
  quantityRemaining: 4,
  photoPath: photoPath,
  pickupPointId: 'pickup-1',
  createdAt: DateTime(2026, 12, 13),
  expiresAt: DateTime(2026, 12, 14),
);

class _RecordingClient extends http.BaseClient {
  http.BaseRequest? request;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    this.request = request;
    final body = jsonEncode({
      'data': {
        'id': 'donation-1',
        'donorId': 'donor-1',
        'donorName': 'Donatur',
        'name': 'Makanan baru',
        'categoryId': 1,
        'description': 'Deskripsi baru',
        'quantityTotal': 4,
        'quantityRemaining': 4,
        'photoPath': '/uploads/donations/updated.jpg',
        'pickupPointId': 'pickup-1',
        'createdAt': '2026-12-13T00:00:00.000Z',
        'expiresAt': '2026-12-14T00:00:00.000Z',
      },
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

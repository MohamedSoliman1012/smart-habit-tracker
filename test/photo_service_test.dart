import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/services/photo_service.dart';

void main() {
  test('rejects wrong extension', () async {
    final r = await PhotoService.validate(Uint8List(100), 'file.pdf');
    expect(r, contains('JPG, PNG or WebP'));
  });

  test('rejects a fake image with a valid extension', () async {
    final fake = Uint8List.fromList(List.filled(100, 7));
    final r = await PhotoService.validate(fake, 'photo.png');
    expect(r, 'This file is not a real image');
  });

  test('rejects too large files', () async {
    final big = Uint8List(PhotoService.maxBytes + 1);
    final r = await PhotoService.validate(big, 'photo.jpg');
    expect(r, contains('too large'));
  });
}

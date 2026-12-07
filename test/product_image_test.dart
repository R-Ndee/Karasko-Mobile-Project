import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:karasko_mobile_project/models/product.dart';
import 'package:karasko_mobile_project/services/storage_service.dart';

void main() {
  group('Product imagePath compatibility', () {
    test('fromMap reads imagePath when present', () {
      final map = <String, dynamic>{
        'id': 'p1',
        'name': 'Kopi',
        'basePrice': 20000,
        'imageUrl': 'https://example.com/a.jpg',
        'imagePath': 'products/123.jpg',
      };
      final product = Product.fromMap(map);
      expect(product.imageUrl, 'https://example.com/a.jpg');
      expect(product.imagePath, 'products/123.jpg');
    });

    test('old product without imagePath stays null', () {
      final map = <String, dynamic>{
        'id': 'p2',
        'name': 'Teh',
        'basePrice': 15000,
        'imageUrl': 'https://old.example.com/b.png',
      };
      final product = Product.fromMap(map);
      expect(product.imageUrl, 'https://old.example.com/b.png');
      expect(product.imagePath, isNull);
    });

    test('product without image has null imageUrl and imagePath', () {
      final map = <String, dynamic>{
        'id': 'p3',
        'name': 'Air',
        'basePrice': 5000,
      };
      final product = Product.fromMap(map);
      expect(product.imageUrl, isNull);
      expect(product.imagePath, isNull);
    });

    test('toMap serializes imagePath', () {
      final product = Product(
        id: 'p4',
        name: 'Kopi',
        description: '',
        category: 'Coffee',
        basePrice: 20000,
        imageUrl: 'https://example.com/a.jpg',
        imagePath: 'products/123.jpg',
      );
      final map = product.toMap();
      expect(map['imageUrl'], 'https://example.com/a.jpg');
      expect(map['imagePath'], 'products/123.jpg');
    });

    test('toMap keeps null imagePath for old-style products', () {
      final product = Product(
        id: 'p5',
        name: 'Kopi',
        description: '',
        category: 'Coffee',
        basePrice: 20000,
        imageUrl: 'https://old.example.com/b.png',
      );
      final map = product.toMap();
      expect(map['imagePath'], isNull);
    });

    test('copyWith preserves imagePath by default', () {
      final product = Product(
        id: 'p6',
        name: 'Kopi',
        description: '',
        category: 'Coffee',
        basePrice: 20000,
        imagePath: 'products/old.jpg',
      );
      final copied = product.copyWith(name: 'Kopi Baru');
      expect(copied.imagePath, 'products/old.jpg');
    });

    test('copyWith can update imagePath', () {
      final product = Product(
        id: 'p7',
        name: 'Kopi',
        description: '',
        category: 'Coffee',
        basePrice: 20000,
        imagePath: 'products/old.jpg',
      );
      final copied = product.copyWith(imagePath: 'products/new.jpg');
      expect(copied.imagePath, 'products/new.jpg');
    });

    test('copyWith can clear imagePath with null', () {
      final product = Product(
        id: 'p8',
        name: 'Kopi',
        description: '',
        category: 'Coffee',
        basePrice: 20000,
        imagePath: 'products/old.jpg',
      );
      final copied = product.copyWith(imagePath: null);
      expect(copied.imagePath, isNull);
    });
  });

  group('StorageService helpers', () {
    test('isSupportedPath supports allowed extensions', () {
      expect(StorageService.isSupportedPath('a.jpg'), isTrue);
      expect(StorageService.isSupportedPath('a.JPEG'), isTrue);
      expect(StorageService.isSupportedPath('a.png'), isTrue);
      expect(StorageService.isSupportedPath('a.webp'), isTrue);
      expect(StorageService.isSupportedPath('a.gif'), isFalse);
      expect(StorageService.isSupportedPath('a.pdf'), isFalse);
    });

    test('isValidProductPath validates karasko product paths', () {
      expect(StorageService.isValidProductPath('products/123.jpg'), isTrue);
      expect(StorageService.isValidProductPath('products/a/b.jpg'), isTrue);
      expect(StorageService.isValidProductPath('other/123.jpg'), isFalse);
      expect(StorageService.isValidProductPath('products/../x.jpg'), isFalse);
      expect(StorageService.isValidProductPath(null), isFalse);
      expect(StorageService.isValidProductPath(''), isFalse);
    });

    test('extractStoragePath handles relative path', () {
      expect(
        StorageService.extractStoragePath('products/123.jpg'),
        'products/123.jpg',
      );
    });

    test('extractStoragePath rejects supabase url when host not configured', () {
      const url =
          'https://example.supabase.co/storage/v1/object/public/karasko-images/products/123.jpg';
      expect(StorageService.extractStoragePath(url), isNull);
    });

    test('extractStoragePath rejects external or old urls', () {
      expect(
        StorageService.extractStoragePath('https://old.firebase.com/img.jpg'),
        isNull,
      );
      expect(
        StorageService.extractStoragePath('https://example.com/products/x.jpg'),
        isNull,
      );
    });

    test('extractStoragePath rejects url from foreign host', () {
      const url =
          'https://evil.example.com/storage/v1/object/public/karasko-images/products/x.jpg';
      expect(StorageService.extractStoragePath(url), isNull);
    });
  });

  group('StorageService uuid and validation', () {
    test('generateProductImagePath uses products folder and uuid', () {
      final path = StorageService.generateProductImagePath('p1', 'jpg');
      expect(path.startsWith('products/'), isTrue);
      expect(path.endsWith('.jpg'), isTrue);
      final name = path.split('/').last.split('.').first;
      // UUID v4 has 36 chars with hyphens.
      expect(name.length, 36);
    });

    test('isValidImageBytes validates jpeg/png/webp magic bytes', () {
      final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      final png = Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ]);
      final webp = Uint8List.fromList([
        0x52,
        0x49,
        0x46,
        0x46,
        0x00,
        0x00,
        0x00,
        0x00,
        0x57,
        0x45,
        0x42,
        0x50,
      ]);
      expect(StorageService.isValidImageBytes(jpeg, 'jpg'), isTrue);
      expect(StorageService.isValidImageBytes(png, 'png'), isTrue);
      expect(StorageService.isValidImageBytes(webp, 'webp'), isTrue);

      final fakeJpeg = Uint8List.fromList([0x00, 0x00, 0x00]);
      expect(StorageService.isValidImageBytes(fakeJpeg, 'jpg'), isFalse);
      expect(StorageService.isValidImageBytes(png, 'jpg'), isFalse);
    });
  });
}

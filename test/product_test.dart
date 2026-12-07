import 'package:flutter_test/flutter_test.dart';
import 'package:karasko_mobile_project/models/product.dart';

void main() {
  group('Product price schema migration', () {
    test(
      'old schema Small/Medium/Large migrates Regular = old Medium price',
      () {
        final map = <String, dynamic>{
          'id': 'p1',
          'name': 'Kopi Susu',
          'basePrice': 20000,
          'sizeExtraPrices': <String, dynamic>{
            'small': 0,
            'medium': 4000,
            'large': 8000,
          },
        };

        final product = Product.fromMap(map);

        // Regular final price == old Medium final price (20000 + 4000)
        expect(product.basePrice, 24000);
        expect(product.getExtraPriceForSize('regular'), 0);
        expect(
          product.basePrice + product.getExtraPriceForSize('regular'),
          24000,
        );

        // Large final price == old Large final price (20000 + 8000)
        expect(product.getExtraPriceForSize('large'), 4000);
        expect(
          product.basePrice + product.getExtraPriceForSize('large'),
          28000,
        );
      },
    );

    test('old schema detection uses regular key, not large', () {
      // Dokumen lama memiliki key large; tidak boleh dianggap skema baru.
      final map = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 10000,
        'sizeExtraPrices': <String, dynamic>{'medium': 2000, 'large': 5000},
      };
      final product = Product.fromMap(map);
      expect(product.basePrice, 12000); // 10000 + 2000
      expect(product.getExtraPriceForSize('large'), 3000); // 5000 - 2000
    });

    test('new schema Regular/Large keeps values', () {
      final map = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 24000,
        'sizeExtraPrices': <String, dynamic>{'regular': 0, 'large': 4000},
      };
      final product = Product.fromMap(map);
      expect(product.basePrice, 24000);
      expect(product.getExtraPriceForSize('regular'), 0);
      expect(product.getExtraPriceForSize('large'), 4000);
    });

    test('parsed result only has regular and large keys', () {
      final map = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 20000,
        'sizeExtraPrices': <String, dynamic>{
          'small': 0,
          'medium': 4000,
          'large': 8000,
        },
      };
      final product = Product.fromMap(map);
      expect(product.sizeExtraPrices.keys.toSet(), {'regular', 'large'});
    });

    test('toMap does not serialize legacy keys', () {
      final map = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 20000,
        'sizeExtraPrices': <String, dynamic>{
          'small': 0,
          'medium': 4000,
          'large': 8000,
        },
      };
      final product = Product.fromMap(map);
      final out = product.toMap();
      final sep = out['sizeExtraPrices'] as Map;
      expect(sep.keys.toSet(), {'regular', 'large'});
      expect(sep.containsKey('small'), isFalse);
      expect(sep.containsKey('medium'), isFalse);
    });

    test('copyWith preserves normalized sizeExtraPrices (no legacy keys)', () {
      final map = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 20000,
        'sizeExtraPrices': <String, dynamic>{
          'small': 0,
          'medium': 4000,
          'large': 8000,
        },
      };
      final product = Product.fromMap(map);
      final copied = product.copyWith(name: 'Kopi Baru');
      final out = copied.toMap();
      final sep = out['sizeExtraPrices'] as Map;
      expect(sep.keys.toSet(), {'regular', 'large'});
    });

    test('incomplete/null sizeExtraPrices falls back to defaults', () {
      final mapNull = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 20000,
        'sizeExtraPrices': null,
      };
      final pNull = Product.fromMap(mapNull);
      expect(pNull.basePrice, 20000);
      expect(pNull.sizeExtraPrices['regular'], 0);
      expect(pNull.sizeExtraPrices['large'], 4000);

      final mapPartial = <String, dynamic>{
        'name': 'Kopi',
        'basePrice': 24000,
        'sizeExtraPrices': <String, dynamic>{'regular': 0},
      };
      final pPartial = Product.fromMap(mapPartial);
      expect(pPartial.basePrice, 24000);
      expect(pPartial.sizeExtraPrices['regular'], 0);
      // large missing -> default
      expect(pPartial.sizeExtraPrices['large'], 4000);
    });

    test('normalizePricing agrees with fromMap (OrderService consistency)', () {
      final raw = <String, dynamic>{
        'basePrice': 20000,
        'sizeExtraPrices': <String, dynamic>{
          'small': 0,
          'medium': 4000,
          'large': 8000,
        },
      };
      final normalized = Product.normalizePricing(
        rawBasePrice: raw['basePrice'],
        rawExtra: raw['sizeExtraPrices'],
      );
      final product = Product.fromMap(raw);
      expect(normalized.basePrice, product.basePrice);
      expect(normalized.sizeExtraPrices, product.sizeExtraPrices);
    });
  });
}

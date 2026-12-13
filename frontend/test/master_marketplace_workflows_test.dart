import 'package:flutter_test/flutter_test.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/features/home/data/models/book_model.dart';

void main() {
  group('Master Marketplace Account & Model Verification', () {
    test('Default userType is customer and activeExperience is customer', () {
      expect(ApiService.userType, equals(UserType.customer));
      expect(ApiService.activeExperience, equals(UserType.customer));
      expect(ApiService.activeExperience.name, equals('customer'));
    });

    test(
      'BookModel correctly parses commercial terms, conditions, and video URL',
      () {
        final json = {
          'id': '101',
          'title': 'Tactile Editorial Systems',
          'author': 'Massimo Vignelli',
          'price': 450.0,
          'category': 'Design',
          'condition': 'Like New',
          'binding_type': 'Hardcover',
          'listing_type': 'sell',
          'is_price_negotiable': true,
          'shipping_preference': 'both',
          'defects_description': 'Pristine condition with protective sleeve.',
          'video_url': '/images/vignelli_proof.mp4',
          'rental_price': 50.0,
          'rental_duration': 'weekly',
          'min_rental_days': 7,
          'max_rental_days': 30,
          'security_deposit': 150.0,
          'rental_terms': 'Handle with cotton gloves.',
          'lending_duration_days': 14,
          'lending_terms': 'Free borrow for design scholars.',
          'stock': 4,
          'approval_status': 'approved',
          'condition_verification': 'verified',
        };

        final book = BookModel.fromJson(json);

        expect(book.id, equals('101'));
        expect(book.title, equals('Tactile Editorial Systems'));
        expect(book.commercialListingType, equals('sell'));
        expect(book.bindingType, equals('Hardcover'));
        expect(book.isPriceNegotiable, isTrue);
        expect(book.videoUrl, equals('/images/vignelli_proof.mp4'));
        expect(book.rentalPrice, equals(50.0));
        expect(book.securityDeposit, equals(150.0));
        expect(
          book.defectsDescription,
          equals('Pristine condition with protective sleeve.'),
        );
        expect(book.canBuy, isTrue);
      },
    );

    test('BookModel parses rent and lend intentions correctly', () {
      final rentJson = {
        'id': '102',
        'title': 'Organic Chemistry Vol II',
        'author': 'Paula Y. Bruice',
        'price': 0.0,
        'category': 'Academic',
        'listing_type': 'rent',
        'rental_price': 80.0,
        'security_deposit': 200.0,
        'can_buy': false,
        'can_rent': true,
        'can_borrow': false,
      };
      final rentBook = BookModel.fromJson(rentJson);
      expect(rentBook.commercialListingType, equals('rent'));
      expect(rentBook.rentalPrice, equals(80.0));
      expect(rentBook.canRent, isTrue);
      expect(rentBook.canBuy, isFalse);

      final lendJson = {
        'id': '103',
        'title': 'The Pragmatic Programmer',
        'author': 'Andy Hunt',
        'price': 0.0,
        'category': 'Tech',
        'listing_type': 'lend',
        'lending_duration_days': 21,
        'security_deposit': 100.0,
        'can_buy': false,
        'can_rent': false,
        'can_borrow': true,
      };
      final lendBook = BookModel.fromJson(lendJson);
      expect(lendBook.commercialListingType, equals('lend'));
      expect(lendBook.lendingDurationDays, equals(21));
      expect(lendBook.canBorrow, isTrue);
      expect(lendBook.canBuy, isFalse);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_hero_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Task 1 — HomeHeroSection Editorial Hero Image Tests', () {
    test('Bundled hero asset exists in asset bundle', () async {
      final data = await rootBundle.load('assets/images/hero.png');
      expect(data.lengthInBytes, greaterThan(0));
    });

    for (final entry in <String, Size>{
      'Mobile (360x800)': const Size(360, 800),
      'Tablet (768x1024)': const Size(768, 1024),
      'Desktop (1440x900)': const Size(1440, 900),
    }.entries) {
      testWidgets(
        'HomeHeroSection displays bundled hero image cleanly on ${entry.key}',
        (tester) async {
          tester.view.physicalSize = entry.value;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(size: entry.value),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: HomeHeroSection(
                      onExplorePressed: () {},
                      onExploreCatalogPressed: () {},
                      onSellPressed: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Hero headline, copy, search, and CTA buttons match redesigned editorial hero
          expect(
            find.text('Discover, Borrow & Share\nBooks Around You'),
            findsOneWidget,
          );
          expect(find.text('ONE WORLD · THREE WAYS TO READ'), findsOneWidget);
          expect(
            find.textContaining(
              'Explore verified new and pre-owned print editions',
            ),
            findsOneWidget,
          );
          expect(find.text('Get Started'), findsOneWidget);
          expect(find.text('Sign In'), findsOneWidget);
          expect(find.text('Browse Books'), findsOneWidget);
          expect(find.text('Explore Catalog'), findsOneWidget);
          expect(find.byType(TextField), findsOneWidget);

          // Bundled editorial hero image widget is rendered
          expect(find.byType(HeroEditorialImage), findsOneWidget);
          final heroImage = find.descendant(
            of: find.byType(HeroEditorialImage),
            matching: find.byType(Image),
          );
          expect(heroImage, findsOneWidget);
          final imageWidget = tester.widget<Image>(heroImage);
          expect(imageWidget.fit, equals(BoxFit.cover));
          expect(imageWidget.image, isA<AssetImage>());
          expect(
            (imageWidget.image as AssetImage).assetName,
            equals('assets/images/hero.png'),
          );

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'HeroEditorialImage shows sensible fallback when asset fails to load',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 400,
                  child: HeroEditorialImage(
                    assetPath: 'assets/images/non_existent_hero.png',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('THE TACTILE ARCHIVE'), findsOneWidget);
        expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

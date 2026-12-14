import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opfan/features/custom_character/data/models/custom_character_model.dart';
import 'package:opfan/shared/widgets/atoms/custom_character_card.dart';
import 'package:opfan/shared/widgets/atoms/universal_image.dart';

import '../../../testable_widget.dart';

CustomCharacterModel _character(String image) => CustomCharacterModel(
  name: 'Luffy Jr',
  affiliations: const [],
  image: image,
  occupation: const [],
  bounty: '1.500.000',
);

void main() {
  group('CustomCharacterCard behaviour', () {
    Future<void> pumpCard(
      WidgetTester tester,
      CustomCharacterModel character,
    ) => tester.pumpWidget(
      getTestableWidget(
        Scaffold(
          body: SizedBox(
            width: 200,
            height: 300,
            child: CustomCharacterCard(character: character),
          ),
        ),
      ),
    );

    testWidgets('shows its own placeholder for a dead placeholder url', (
      tester,
    ) async {
      await pumpCard(
        tester,
        _character(
          'https://via.placeholder.com/300x400/FF6B6B/FFFFFF?text=Personagem',
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(UniversalImage), findsNothing);
      expect(find.text('No Image'), findsOneWidget);
    });

    testWidgets('shows its own placeholder for an empty url', (tester) async {
      await pumpCard(tester, _character(''));

      expect(find.byType(UniversalImage), findsNothing);
      expect(find.text('No Image'), findsOneWidget);
    });

    testWidgets('renders a loadable url through UniversalImage', (
      tester,
    ) async {
      await pumpCard(tester, _character('assets/logo/splash_logo.png'));

      expect(find.byType(UniversalImage), findsOneWidget);
      expect(find.text('No Image'), findsNothing);
    });
  });
}

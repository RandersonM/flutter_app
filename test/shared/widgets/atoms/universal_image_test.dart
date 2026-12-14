import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opfan/shared/widgets/atoms/circle_avatar.dart';
import 'package:opfan/shared/widgets/atoms/universal_image.dart';

import '../../../testable_widget.dart';

const _deadUrl =
    'https://via.placeholder.com/300x400/FF6B6B/FFFFFF?text=Personagem+Customizado';

void main() {
  group('isLoadableImageUrl', () {
    test('rejects empty, blank and null urls', () {
      expect(isLoadableImageUrl(null), isFalse);
      expect(isLoadableImageUrl(''), isFalse);
      expect(isLoadableImageUrl('   '), isFalse);
    });

    test('rejects the dead placeholder host stored by older versions', () {
      expect(isLoadableImageUrl(_deadUrl), isFalse);
      expect(
        isLoadableImageUrl('https://via.placeholder.com/512x512/000/FFF'),
        isFalse,
      );
    });

    test('accepts real urls, assets and data uris', () {
      expect(isLoadableImageUrl('https://example.com/luffy.png'), isTrue);
      expect(isLoadableImageUrl('assets/logo/splash_logo.png'), isTrue);
      expect(isLoadableImageUrl('data:image/png;base64,AAAA'), isTrue);
    });
  });

  group('UniversalImage behaviour', () {
    testWidgets('renders the placeholder, not an image, for an empty url', (
      tester,
    ) async {
      await tester.pumpWidget(
        getTestableWidget(const Scaffold(body: UniversalImage(imageUrl: ''))),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(Container), findsOneWidget);
    });

    testWidgets('renders the placeholder for a dead placeholder url', (
      tester,
    ) async {
      await tester.pumpWidget(
        getTestableWidget(
          const Scaffold(body: UniversalImage(imageUrl: _deadUrl)),
        ),
      );

      expect(find.byType(Image), findsNothing);
    });

    testWidgets('prefers the caller placeholder over the default one', (
      tester,
    ) async {
      await tester.pumpWidget(
        getTestableWidget(
          const Scaffold(
            body: UniversalImage(
              imageUrl: _deadUrl,
              placeholder: Text('no image'),
            ),
          ),
        ),
      );

      expect(find.text('no image'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });

  group('CircleAvatarAtom behaviour', () {
    testWidgets('shows the fallback icon for a dead placeholder url', (
      tester,
    ) async {
      await tester.pumpWidget(
        getTestableWidget(
          const Scaffold(body: CircleAvatarAtom(imageUrl: _deadUrl)),
        ),
      );

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isNull);
      expect(find.byType(Icon), findsOneWidget);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:opfan/core/services/gemini/i_gemini_service.dart';
import 'package:opfan/core/services/one_piece/crew_image_service.dart';

class _MockGeminiService extends Mock implements IGeminiService {}

void main() {
  late _MockGeminiService gemini;
  late CrewImageService service;

  setUp(() {
    gemini = _MockGeminiService();
    service = CrewImageService(geminiService: gemini);
  });

  void stubGenerateImage(String? url) => when(
    () => gemini.generateImage(prompt: any(named: 'prompt')),
  ).thenAnswer((_) async => url);

  group('CrewImageService behaviour', () {
    test('returns the generated jolly roger', () async {
      stubGenerateImage('data:image/png;base64,AAAA');

      final url = await service.generateJollyRogerImage(
        crewName: 'Straw Hats',
        prompt: 'skull with a straw hat',
      );

      expect(url, 'data:image/png;base64,AAAA');
    });

    test(
      'returns nothing instead of a dead placeholder when Gemini fails',
      () async {
        stubGenerateImage(null);

        final jollyRoger = await service.generateJollyRogerImage(
          crewName: 'Straw Hats',
          prompt: 'skull with a straw hat',
        );
        final boat = await service.generateBoatImage(
          crewName: 'Straw Hats',
          prompt: 'a caravel',
        );

        expect(jollyRoger, isNull);
        expect(boat, isNull);
      },
    );

    test('treats an empty answer as no image', () async {
      stubGenerateImage('');

      final url = await service.generateBoatImage(
        crewName: 'Straw Hats',
        prompt: 'a caravel',
      );

      expect(url, isNull);
    });

    test('does not cache a failed generation', () async {
      stubGenerateImage(null);
      await service.generateJollyRogerImage(
        crewName: 'Straw Hats',
        prompt: 'skull',
      );

      stubGenerateImage('https://example.com/skull.png');
      final url = await service.generateJollyRogerImage(
        crewName: 'Straw Hats',
        prompt: 'skull',
      );

      expect(url, 'https://example.com/skull.png');
      verify(
        () => gemini.generateImage(prompt: any(named: 'prompt')),
      ).called(2);
    });
  });
}

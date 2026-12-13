import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:opfan/features/custom_character/data/models/custom_character_model.dart';
import 'package:opfan/features/custom_character/data/repository/i_custom_character_repository.dart';
import 'package:opfan/features/duels/data/models/fighting_style_model.dart';
import 'package:opfan/features/home/data/repository/i_featured_character_repository.dart';
import 'package:opfan/features/vegapunk_chat/tools/handlers/get_character_info_handler.dart';
import 'package:opfan/features/vegapunk_chat/tools/models/tool_call.dart';

class _MockFeaturedCharacterRepository extends Mock
    implements IFeaturedCharacterRepository {}

class _MockCustomCharacterRepository extends Mock
    implements ICustomCharacterRepository {}

final _dataUriImage = 'data:image/png;base64,${'A' * 2000}';

CustomCharacterModel _character({
  String name = 'Luffy',
  String? description = 'Captain of the Straw Hat Pirates.',
}) => CustomCharacterModel(
  name: name,
  nickname: 'Straw Hat',
  devilFruit: 'Gomu Gomu no Mi',
  haki: const ['Conqueror'],
  affiliations: const ['Straw Hat Pirates'],
  image: _dataUriImage,
  occupation: const ['Captain'],
  fightingStyle: FightingStyleModel(
    type: 'fighter',
    attacks: const ['Gum-Gum Pistol'],
  ),
  bounty: '3.000.000.000',
  signo: 'Taurus',
  crew: 'Straw Hat Pirates',
  status: 'alive',
  race: 'human',
  age: 19,
  birthDate: DateTime(2000, 5, 5),
  description: description,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

void main() {
  late _MockFeaturedCharacterRepository featured;
  late _MockCustomCharacterRepository custom;
  late GetCharacterInfoHandler handler;

  setUp(() {
    featured = _MockFeaturedCharacterRepository();
    custom = _MockCustomCharacterRepository();
    handler = GetCharacterInfoHandler(
      featuredCharacterRepository: featured,
      customCharacterRepository: custom,
    );
    when(
      () => featured.searchOnePieceCharacters(any()),
    ).thenAnswer((_) async => []);
    when(
      () => custom.searchCustomCharactersByName(any()),
    ).thenAnswer((_) async => []);
  });

  Future<Map<String, dynamic>> payload() async {
    final result = await handler.execute(
      const ToolCall(
        name: 'getCharacterInfo',
        arguments: {'characterName': 'Luffy'},
      ),
    );
    expect(result.isError, isFalse);
    return jsonDecode(result.content) as Map<String, dynamic>;
  }

  group('GetCharacterInfoHandler behaviour', () {
    test('sends facts only, never the image or the dates', () async {
      when(
        () => featured.searchOnePieceCharacters(any()),
      ).thenAnswer((_) async => [_character()]);

      final json = await payload();
      final character = (json['characters'] as List).single as Map;

      expect(character['name'], 'Luffy');
      expect(character['source'], 'featured');
      expect(character['devilFruit'], 'Gomu Gomu no Mi');
      expect(character['bounty'], '3.000.000.000');
      expect(character['fightingStyle'], {
        'type': 'fighter',
        'attacks': ['Gum-Gum Pistol'],
      });
      expect(character.keys, isNot(contains('image')));
      expect(character.keys, isNot(contains('birthDate')));
      expect(character.keys, isNot(contains('signo')));
      expect(jsonEncode(json), isNot(contains('base64')));
      expect(jsonEncode(json).length, lessThan(600));
    });

    test('truncates a long description', () async {
      when(
        () => custom.searchCustomCharactersByName(any()),
      ).thenAnswer((_) async => [_character(description: 'lore ' * 500)]);

      final json = await payload();
      final character = (json['characters'] as List).single as Map;

      expect(character['source'], 'custom');
      expect(
        (character['description'] as String).length,
        GetCharacterInfoHandler.maxDescriptionChars + 1,
      );
      expect(character['description'], endsWith('…'));
    });

    test('keeps at most a few matches, featured first', () async {
      when(() => featured.searchOnePieceCharacters(any())).thenAnswer(
        (_) async => [_character(name: 'Luffy'), _character(name: 'Luffy Jr')],
      );
      when(() => custom.searchCustomCharactersByName(any())).thenAnswer(
        (_) async => [_character(name: 'My Luffy'), _character(name: 'Other')],
      );

      final json = await payload();
      final names = (json['characters'] as List)
          .map((c) => (c as Map)['name'])
          .toList();

      expect(names.length, GetCharacterInfoHandler.maxCharactersInPayload);
      expect(names, ['Luffy', 'Luffy Jr', 'My Luffy']);
    });

    test('reports a miss in plain text', () async {
      final result = await handler.execute(
        const ToolCall(
          name: 'getCharacterInfo',
          arguments: {'characterName': 'Nobody'},
        ),
      );

      expect(result.isError, isFalse);
      expect(result.content, contains('No character found'));
    });

    test('rejects a missing name without throwing', () async {
      final result = await handler.execute(
        const ToolCall(name: 'getCharacterInfo', arguments: {}),
      );

      expect(result.isError, isTrue);
    });
  });
}

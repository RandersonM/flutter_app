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
      final character = json['character'] as Map;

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
      expect(character.keys, isNot(contains('id')));
      expect(character.keys, isNot(contains('userId')));
      expect(jsonEncode(json), isNot(contains('base64')));
      expect(jsonEncode(json).length, lessThan(600));
    });

    test('truncates a long description', () async {
      when(
        () => custom.searchCustomCharactersByName(any()),
      ).thenAnswer((_) async => [_character(description: 'lore ' * 500)]);

      final json = await payload();
      final character = json['character'] as Map;

      expect(character['source'], 'custom');
      expect(
        (character['description'] as String).length,
        GetCharacterInfoHandler.maxDescriptionChars + 1,
      );
      expect(character['description'], endsWith('…'));
    });

    test('stays under the chat tool budget with a full description', () async {
      when(
        () => featured.searchOnePieceCharacters(any()),
      ).thenAnswer((_) async => [_character(description: 'lore ' * 500)]);
      when(() => custom.searchCustomCharactersByName(any())).thenAnswer(
        (_) async => [
          for (var i = 0; i < GetCharacterInfoHandler.maxOtherMatches; i++)
            _character(name: 'Luffy variant number $i'),
        ],
      );

      final json = await payload();

      expect(jsonEncode(json).length, lessThan(1500));
    });

    test('sends the first match in full and the others by name', () async {
      when(() => featured.searchOnePieceCharacters(any())).thenAnswer(
        (_) async => [_character(name: 'Luffy'), _character(name: 'Luffy Jr')],
      );
      when(() => custom.searchCustomCharactersByName(any())).thenAnswer(
        (_) async => [
          for (var i = 1; i <= GetCharacterInfoHandler.maxOtherMatches; i++)
            _character(name: 'Custom $i'),
        ],
      );

      final json = await payload();

      expect((json['character'] as Map)['name'], 'Luffy');
      expect(json['otherMatches'], [
        'Luffy Jr',
        'Custom 1',
        'Custom 2',
        'Custom 3',
        'Custom 4',
      ]);
    });

    test('omits otherMatches for a single match', () async {
      when(
        () => featured.searchOnePieceCharacters(any()),
      ).thenAnswer((_) async => [_character()]);

      final json = await payload();

      expect(json.keys, isNot(contains('otherMatches')));
    });

    test('copes with no fighting style and no description', () async {
      when(() => custom.searchCustomCharactersByName(any())).thenAnswer(
        (_) async => [
          CustomCharacterModel(
            name: 'Blank',
            affiliations: const [],
            image: '',
            occupation: const [],
            bounty: '',
            description: '',
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 1),
          ),
        ],
      );

      final json = await payload();
      final character = json['character'] as Map;

      expect(character['name'], 'Blank');
      expect(character.keys, isNot(contains('fightingStyle')));
      expect(character.keys, isNot(contains('description')));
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

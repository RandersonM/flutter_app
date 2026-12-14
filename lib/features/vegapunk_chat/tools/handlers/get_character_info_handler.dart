import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:opfan/features/custom_character/data/models/custom_character_model.dart';
import 'package:opfan/features/custom_character/data/repository/i_custom_character_repository.dart';
import 'package:opfan/features/home/data/repository/i_featured_character_repository.dart';

import '../models/tool_call.dart';
import '../models/tool_result.dart';
import '../tool_handler.dart';

/// [ToolHandler] that searches for a character in the featured and custom characters databases.
///
/// Invoked when Gemma emits:
/// ```json
/// {"name": "getCharacterInfo", "arguments": {"characterName": "Luffy"}}
/// ```
class GetCharacterInfoHandler extends ToolHandler {
  GetCharacterInfoHandler({
    required this._featuredCharacterRepository,
    required this._customCharacterRepository,
  });

  final IFeaturedCharacterRepository _featuredCharacterRepository;
  final ICustomCharacterRepository _customCharacterRepository;

  /// A name search can match several characters, but the chat truncates tool
  /// JSON at 1500 chars (`VegapunkChatRepository`) and one record with a
  /// description is ~900 of them, so only the first match is sent in full;
  /// the others go as names the model can ask about.
  static const int maxOtherMatches = 5;

  /// Lore descriptions run to several paragraphs; the model only needs the
  /// opening to answer, and the rest would push the other fields out.
  static const int maxDescriptionChars = 400;

  @override
  String get name => 'getCharacterInfo';

  @override
  String get description =>
      'Fetch stats, devil fruit, and lore for a specific One Piece character from the database.';

  @override
  String get descriptionPt =>
      'Busca status, akuma no mi e lore de um personagem específico de One Piece no banco de dados.';

  @override
  Map<String, String> get parameterDescriptions => {
    'characterName':
        'The name of the character to search for (e.g., "Luffy", "Zoro").',
  };

  @override
  Map<String, String> get parameterDescriptionsPt => {
    'characterName':
        'O nome do personagem a ser buscado (ex: "Luffy", "Zoro").',
  };

  @override
  Future<ToolResult> execute(ToolCall call) async {
    debugPrint(
      'GetCharacterInfoHandler: fetching character info for ${call.arguments['characterName']}',
    );

    try {
      final characterName = call.arguments['characterName'] as String?;

      if (characterName == null || characterName.trim().isEmpty) {
        return ToolResult.error(
          toolName: name,
          reason: 'characterName parameter is required.',
        );
      }

      // Search in featured characters (canonical One Piece characters)
      final featuredCharacters = await _featuredCharacterRepository
          .searchOnePieceCharacters(characterName.trim());

      // Search in custom characters (user created characters)
      final customCharacters = await _customCharacterRepository
          .searchCustomCharactersByName(characterName.trim());

      if (featuredCharacters.isEmpty && customCharacters.isEmpty) {
        return ToolResult.success(
          toolName: name,
          content: 'No character found with name "$characterName".',
        );
      }

      final matches = [
        for (final c in featuredCharacters) (character: c, source: 'featured'),
        for (final c in customCharacters) (character: c, source: 'custom'),
      ];
      final first = matches.first;
      final others = matches
          .skip(1)
          .take(maxOtherMatches)
          .map((m) => m.character.name)
          .toList();

      return ToolResult.success(
        toolName: name,
        content: jsonEncode({
          'character': _serialize(first.character, source: first.source),
          if (others.isNotEmpty) 'otherMatches': others,
        }),
      );
    } catch (e) {
      debugPrint('GetCharacterInfoHandler: error — $e');
      return ToolResult.error(toolName: name, reason: e.toString());
    }
  }

  /// The model gets facts only: the image (a URL or a data URI of several
  /// hundred KB) and the dates would fill its context before the description.
  Map<String, dynamic> _serialize(
    CustomCharacterModel character, {
    required String source,
  }) {
    final style = character.fightingStyle;
    return {
      'source': source,
      'name': character.name,
      if (_hasText(character.nickname)) 'nickname': character.nickname,
      if (_hasText(character.devilFruit)) 'devilFruit': character.devilFruit,
      if (character.haki case final haki? when haki.isNotEmpty) 'haki': haki,
      if (character.affiliations.isNotEmpty)
        'affiliations': character.affiliations,
      if (character.occupation.isNotEmpty) 'occupation': character.occupation,
      if (style != null)
        'fightingStyle': {
          if (_hasText(style.name)) 'name': style.name,
          'type': style.type,
          if (style.weapons case final weapons? when weapons.isNotEmpty)
            'weapons': weapons,
          if (style.attacks case final attacks? when attacks.isNotEmpty)
            'attacks': attacks,
        },
      if (character.bounty.isNotEmpty) 'bounty': character.bounty,
      if (_hasText(character.crew)) 'crew': character.crew,
      if (_hasText(character.status)) 'status': character.status,
      if (_hasText(character.race)) 'race': character.race,
      if (character.age != null) 'age': character.age,
      if (_hasText(character.description))
        'description': _truncate(character.description!),
    };
  }

  static bool _hasText(String? value) => value != null && value.isNotEmpty;

  static String _truncate(String text) => text.length <= maxDescriptionChars
      ? text
      : '${text.substring(0, maxDescriptionChars)}…';
}

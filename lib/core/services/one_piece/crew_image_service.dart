import 'package:flutter/foundation.dart';
import 'package:opfan/core/ai/prompts/index.dart';
import 'package:opfan/core/services/index.dart';

class CrewImageService implements ICrewImageService {
  final IGeminiService _geminiService;
  final Map<String, String> _imageCache = {};

  CrewImageService({required this._geminiService});

  String _getCacheKey(String prefix, String prompt) {
    return '${prefix}_${prompt.hashCode}';
  }

  @override
  void clearCache() {
    _imageCache.clear();
  }

  @override
  Future<String?> generateJollyRogerImage({
    required String crewName,
    required String prompt,
    List<String>? tags,
    String? description,
  }) async {
    final cacheKey = _getCacheKey('jolly_roger_$crewName', prompt);
    if (_imageCache.containsKey(cacheKey)) {
      return _imageCache[cacheKey];
    }

    final enhancedPrompt = _buildJollyRogerPrompt(
      crewName: crewName,
      prompt: prompt,
      tags: tags,
      description: description,
    );

    debugPrint(
      'Crew Image Service: Generating Jolly Roger with prompt: $enhancedPrompt',
    );

    final imageUrl = await _geminiService.generateImage(prompt: enhancedPrompt);

    if (imageUrl != null && imageUrl.isNotEmpty) {
      _imageCache[cacheKey] = imageUrl;
      return imageUrl;
    }

    debugPrint('Crew Image Service: Jolly Roger generation returned no image');
    return null;
  }

  @override
  Future<String?> generateBoatImage({
    required String crewName,
    required String prompt,
    List<String>? tags,
    String? description,
  }) async {
    final cacheKey = _getCacheKey('boat_$crewName', prompt);
    if (_imageCache.containsKey(cacheKey)) {
      return _imageCache[cacheKey];
    }

    final enhancedPrompt = _buildBoatPrompt(
      crewName: crewName,
      prompt: prompt,
      tags: tags,
      description: description,
    );

    debugPrint(
      'Crew Image Service: Generating Boat with prompt: $enhancedPrompt',
    );

    final imageUrl = await _geminiService.generateImage(prompt: enhancedPrompt);

    if (imageUrl != null && imageUrl.isNotEmpty) {
      _imageCache[cacheKey] = imageUrl;
      return imageUrl;
    }

    debugPrint('Crew Image Service: Boat generation returned no image');
    return null;
  }

  String _buildJollyRogerPrompt({
    required String crewName,
    required String prompt,
    List<String>? tags,
    String? description,
  }) {
    return CrewImagePrompt.jollyRoger(
      crewName: crewName,
      prompt: prompt,
      tags: tags,
      description: description,
    );
  }

  String _buildBoatPrompt({
    required String crewName,
    required String prompt,
    List<String>? tags,
    String? description,
  }) {
    return CrewImagePrompt.boat(
      crewName: crewName,
      prompt: prompt,
      tags: tags,
      description: description,
    );
  }
}

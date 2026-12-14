import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:opfan/features/custom_character/data/models/custom_character_model.dart';
import 'package:opfan/features/home/data/repository/i_featured_character_repository.dart';
import 'package:opfan/features/one_piece/bloc/characters_cubit.dart';

class _MockFeaturedCharacterRepository extends Mock
    implements IFeaturedCharacterRepository {}

void main() {
  late _MockFeaturedCharacterRepository repository;

  setUp(() => repository = _MockFeaturedCharacterRepository());

  group('CharactersCubit behaviour', () {
    blocTest<CharactersCubit, CharactersState>(
      'emits a load failure, not a message, when the catalog fails to load',
      setUp: () => when(
        () => repository.getAllOnePieceCharacters(),
      ).thenThrow(Exception('firestore')),
      build: () => CharactersCubit(repository),
      act: (cubit) => cubit.fetchData(),
      expect: () => [
        const CharactersLoading(characters: [], isLoadingMore: false),
        const CharactersError(
          failure: CharactersFailure.loadFailed,
          characters: [],
        ),
      ],
    );

    test('drops a catalog that arrives after close', () async {
      final catalog = Completer<List<CustomCharacterModel>>();
      when(
        () => repository.getAllOnePieceCharacters(),
      ).thenAnswer((_) => catalog.future);
      final cubit = CharactersCubit(repository);

      final fetching = cubit.fetchData();
      await cubit.close();
      catalog.complete(const []);
      await fetching;

      expect(cubit.state, isA<CharactersLoading>());
    });
  });
}

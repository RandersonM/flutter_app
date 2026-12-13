import 'package:flutter_test/flutter_test.dart';
import 'package:opfan/core/ai/prompts/personas/nami_prompt.dart';

void main() {
  group('NamiPrompt behaviour', () {
    // The Nami session has no tools attached (NamiChatBloc executes the tool
    // in Dart and injects the result), so the prompt must never invite a call.
    test('tells the model it has no tools to call, in both languages', () {
      final en = NamiPrompt.system(isPortuguese: false);
      final pt = NamiPrompt.system(isPortuguese: true);

      expect(en, contains('no tools or functions to call'));
      expect(pt, contains('não tem ferramentas nem funções para chamar'));
      expect(en.toLowerCase(), isNot(contains('call the appropriate tool')));
      expect(pt.toLowerCase(), isNot(contains('chame a ferramenta')));
      expect(en.toLowerCase(), isNot(contains('tool results')));
      expect(pt.toLowerCase(), isNot(contains('resultados das ferramentas')));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:opfan/features/crews/data/models/crew_model.dart';
import 'package:opfan/shared/utils/constants.dart';

CrewMember _member(String id, String bounty) =>
    CrewMember(characterId: id, name: id, role: null, bounty: bounty);

CrewModel _crew(List<CrewMember> members) =>
    CrewModel(name: 'Straw Hats', userId: 'alice', members: members);

void main() {
  group('Constants.parseBounty', () {
    test('keeps every digit whatever the separator', () {
      expect(Constants.parseBounty('1.500.000'), 1500000);
      expect(Constants.parseBounty('฿3,000,000,000'), 3000000000);
      expect(Constants.parseBounty('1 000 000'), 1000000);
      expect(Constants.parseBounty('30000000'), 30000000);
    });

    test('reads empty or non-numeric bounties as zero', () {
      expect(Constants.parseBounty(''), 0);
      expect(Constants.parseBounty('unknown'), 0);
      expect(Constants.parseBounty('฿'), 0);
    });
  });

  group('CrewModel.totalBounty', () {
    test('sums dotted bounties as whole berries, not as decimals', () {
      final crew = _crew([_member('luffy', '1.500.000'), _member('zoro', '0')]);

      expect(crew.totalBounty, 1500000);
    });

    test('adds every member whatever the bounty format', () {
      final crew = _crew([
        _member('luffy', '฿3,000,000,000'),
        _member('zoro', '1.111.000.000'),
        _member('nami', '366,000,000'),
        _member('chopper', ''),
        _member('brook', 'unknown'),
      ]);

      expect(crew.totalBounty, 4477000000);
    });

    test('is zero for a crew without members', () {
      expect(_crew(const []).totalBounty, 0);
    });
  });
}

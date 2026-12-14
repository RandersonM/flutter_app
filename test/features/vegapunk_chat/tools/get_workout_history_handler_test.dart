import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:opfan/core/services/config/i_locale_service.dart';
import 'package:opfan/core/services/workout/i_workout_assessment_service.dart';
import 'package:opfan/features/vegapunk_chat/tools/handlers/get_workout_history_handler.dart';
import 'package:opfan/features/vegapunk_chat/tools/models/tool_call.dart';
import 'package:opfan/features/zoro_workout/data/models/workout_assessment_model.dart';

class _MockWorkoutAssessmentService extends Mock
    implements IWorkoutAssessmentService {}

class _FixedLocaleService implements ILocaleService {
  _FixedLocaleService(this.languageCode);

  @override
  final String languageCode;
  @override
  Locale? get locale => Locale(languageCode);
  @override
  Future<void> loadLocale() async {}
  @override
  Future<void> persistLocale(Locale locale) async {}
}

WorkoutAssessmentModel _assessment({
  String monthYear = '2026-09',
  double weight = 60,
  DateTime? updatedAt,
}) => WorkoutAssessmentModel(
  userId: 'alice',
  monthYear: monthYear,
  gender: 'female',
  age: 30,
  height: 165,
  weight: weight,
  waist: 70,
  createdAt: DateTime(2026, 9),
  updatedAt: updatedAt ?? DateTime(2026, 9),
);

void main() {
  late _MockWorkoutAssessmentService workouts;

  setUp(() {
    workouts = _MockWorkoutAssessmentService();
    when(
      () => workouts.getUserAssessmentHistory(),
    ).thenAnswer((_) async => [_assessment()]);
  });

  Future<String> tableFor(String languageCode) async {
    final handler = GetWorkoutHistoryHandler(
      workoutService: workouts,
      localeService: _FixedLocaleService(languageCode),
    );
    final result = await handler.execute(
      const ToolCall(name: 'getWorkoutHistory', arguments: {}),
    );
    return (jsonDecode(result.content) as Map<String, dynamic>)['table']
        as String;
  }

  Future<Map<String, dynamic>> payloadFor(
    List<WorkoutAssessmentModel> history,
  ) async {
    when(
      () => workouts.getUserAssessmentHistory(),
    ).thenAnswer((_) async => history);
    final handler = GetWorkoutHistoryHandler(
      workoutService: workouts,
      localeService: _FixedLocaleService('en'),
    );
    final result = await handler.execute(
      const ToolCall(name: 'getWorkoutHistory', arguments: {}),
    );
    return jsonDecode(result.content) as Map<String, dynamic>;
  }

  group('GetWorkoutHistoryHandler behaviour', () {
    test('writes the table headers in the app language', () async {
      expect(await tableFor('pt'), contains('Mês'));
      expect(await tableFor('en'), isNot(contains('Mês')));
    });

    test('keeps one record per month, the most recently updated', () async {
      final payload = await payloadFor([
        _assessment(
          monthYear: '2026-09',
          weight: 60,
          updatedAt: DateTime(2026, 9, 1),
        ),
        _assessment(
          monthYear: '2026-09',
          weight: 58,
          updatedAt: DateTime(2026, 9, 20),
        ),
      ]);

      final months = (payload['months'] as List).cast<Map<String, dynamic>>();
      expect(months.length, 1);
      expect(months.single['weight_formatted'], '58.0 kg');
      expect('2026-09'.allMatches(payload['table'] as String).length, 1);
    });

    test('keeps only the newest months, newest first', () async {
      final payload = await payloadFor([
        for (var m = 1; m <= 12; m++)
          _assessment(monthYear: '2026-${m.toString().padLeft(2, '0')}'),
      ]);

      final months = (payload['months'] as List).cast<Map<String, dynamic>>();
      expect(months.length, GetWorkoutHistoryHandler.maxMonthsInPayload);
      expect(months.first['monthYear'], '2026-12');
      expect(months.last['monthYear'], '2026-10');
      expect(payload['table'], isNot(contains('2026-09')));
    });

    test('stays under the chat tool budget with full months', () async {
      final payload = await payloadFor([
        for (var m = 1; m <= GetWorkoutHistoryHandler.maxMonthsInPayload; m++)
          WorkoutAssessmentModel(
            userId: 'alice',
            monthYear: '2026-${m.toString().padLeft(2, '0')}',
            gender: 'female',
            age: 30,
            height: 165,
            weight: 61.5,
            waist: 70,
            bodyFatPercentage: 24.5,
            workoutDays: List.generate(20, (d) => d + 1),
            workoutDaysGoal: 20,
            activityLevel: 'moderately active',
            goal: 'lose weight and gain muscle',
            createdAt: DateTime(2026, m),
            updatedAt: DateTime(2026, m),
          ),
      ]);

      expect(jsonEncode(payload).length, lessThan(1500));
    });
  });
}

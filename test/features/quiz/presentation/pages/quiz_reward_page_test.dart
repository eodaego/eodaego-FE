import 'package:eodaego/core/constants/dogam_category.dart';
import 'package:eodaego/core/providers/guest_mode_provider.dart';
import 'package:eodaego/features/collection/domain/entities/catalog_item_detail_entity.dart';
import 'package:eodaego/features/collection/domain/entities/catalog_item_entity.dart';
import 'package:eodaego/features/collection/domain/entities/catalog_summary_entity.dart';
import 'package:eodaego/features/collection/domain/repositories/catalog_repository.dart';
import 'package:eodaego/features/collection/presentation/providers/catalog_provider.dart';
import 'package:eodaego/features/quiz/presentation/providers/quiz_session_provider.dart';
import 'package:eodaego/features/quiz/presentation/quiz_messages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/quiz_page_harness.dart';

class _CountingCatalogRepository implements CatalogRepository {
  int collectCalls = 0;

  @override
  Future<void> collectCatalogItem(String catalogItemId) async => collectCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _answerCorrectly(WidgetTester tester) async {
  await tester.tap(find.text('수달'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 100));
}

List<Override> _memberOverrides({
  required int collected,
  Future<CatalogItemDetailEntity> Function()? detail,
}) => [
  guestRestrictedProvider.overrideWithValue(false),
  catalogSummaryProvider.overrideWith(
    (ref) async => CatalogSummaryEntity(
      totalCount: 24,
      collectedCount: collected,
      collectionRate: collected / 24 * 100,
      collectedByCategory: const {},
    ),
  ),
  catalogItemDetailProvider('a').overrideWith(
    (ref) =>
        detail?.call() ??
        Future.value(
          const CatalogItemDetailEntity(
            id: 'a',
            name: '수달',
            category: DogamCategory.animal,
            feature: '물가에 살아요',
            childDescription: '수달은 물속에서 눈을 뜨고 헤엄칠 수 있어요.',
          ),
        ),
  ),
];

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2000));
  await tester.pump(const Duration(milliseconds: 1000));
}

void main() {
  testWidgets('reward_shows_new_message_when_item_was_not_collected', (
    tester,
  ) async {
    await pumpQuizApp(tester, repo: FakeQuizRepository());
    await _answerCorrectly(tester);

    expect(find.text(rewardNewMessage), findsOneWidget);
    expect(find.text('수달'), findsWidgets);
  });

  testWidgets('reward_shows_again_message_when_already_collected', (
    tester,
  ) async {
    await pumpQuizApp(
      tester,
      repo: FakeQuizRepository(),
      catalog: const [
        CatalogItemEntity(
          id: 'a',
          category: DogamCategory.animal,
          collected: true,
        ),
      ],
    );
    await _answerCorrectly(tester);

    expect(find.text(rewardAgainMessage), findsOneWidget);
    expect(find.text(rewardNewMessage), findsNothing);
  });

  testWidgets('reward_button_opens_collected_item_detail', (tester) async {
    await pumpQuizApp(tester, repo: FakeQuizRepository());
    await _answerCorrectly(tester);

    await tester.tap(find.text('도감 보러 가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('DETAIL_a'), findsOneWidget);
  });

  testWidgets('reward_page_does_not_call_collect_api', (tester) async {
    final catalog = _CountingCatalogRepository();
    await pumpQuizApp(
      tester,
      repo: FakeQuizRepository(),
      extraOverrides: [catalogRepositoryProvider.overrideWithValue(catalog)],
    );
    await _answerCorrectly(tester);

    expect(find.text('정답이에요!'), findsOneWidget);
    expect(catalog.collectCalls, 0);
  });

  testWidgets('reward_page_sends_user_to_scan_when_no_result', (tester) async {
    final container = await pumpQuizApp(tester, repo: FakeQuizRepository());
    container.read(quizSessionProvider.notifier).clear();
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('SCAN_PAGE '), findsOneWidget);
  });

  testWidgets('reward_shows_next_goal_and_fact_for_members', (tester) async {
    await pumpQuizApp(
      tester,
      repo: FakeQuizRepository(),
      extraOverrides: _memberOverrides(collected: 9),
    );
    await _answerCorrectly(tester);
    await _settle(tester);

    expect(find.text('9 / 24 모았어요'), findsOneWidget);
    expect(find.text('1개만 더 모으면 10개예요'), findsOneWidget);
    expect(find.text(rewardFactTitle), findsOneWidget);
    expect(find.text('수달은 물속에서 눈을 뜨고 헤엄칠 수 있어요.'), findsOneWidget);
  });

  testWidgets('reward_omits_fact_when_detail_fails_but_keeps_the_rest', (
    tester,
  ) async {
    await pumpQuizApp(
      tester,
      repo: FakeQuizRepository(),
      extraOverrides: _memberOverrides(
        collected: 9,
        detail: () => Future.error(StateError('detail down')),
      ),
    );
    await _answerCorrectly(tester);
    await _settle(tester);

    expect(find.text(rewardFactTitle), findsNothing);
    expect(find.text('1개만 더 모으면 10개예요'), findsOneWidget);
  });

  testWidgets('reward_shows_all_done_message_when_catalog_is_complete', (
    tester,
  ) async {
    await pumpQuizApp(
      tester,
      repo: FakeQuizRepository(),
      extraOverrides: _memberOverrides(collected: 24),
    );
    await _answerCorrectly(tester);
    await _settle(tester);

    expect(find.text(rewardAllDoneMessage), findsOneWidget);
    expect(find.textContaining('개만 더 모으면'), findsNothing);
  });

  testWidgets('reward_hides_progress_and_fact_for_guests', (tester) async {
    await pumpQuizApp(tester, repo: FakeQuizRepository());
    await _answerCorrectly(tester);
    await _settle(tester);

    expect(find.textContaining('모았어요'), findsNothing);
    expect(find.text(rewardFactTitle), findsNothing);
  });

  testWidgets('reward_another_button_goes_back_to_scan', (tester) async {
    await pumpQuizApp(tester, repo: FakeQuizRepository());
    await _answerCorrectly(tester);
    await _settle(tester);

    await tester.ensureVisible(find.text(rewardAnotherButton));
    await tester.tap(find.text(rewardAnotherButton));
    await tester.pump();
    await tester.pump();

    expect(find.text('SCAN_PAGE '), findsOneWidget);
  });
}

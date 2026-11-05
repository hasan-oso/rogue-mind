import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/progress_service.dart';

/// G11e: research is the only currency outside a match; results unlock things; "3 ads" unlocks; the lab research of two real
/// hours; the daily gift; the energy through the service.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final p = ProgressService.instance;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    p.resetForTests();
  });

  test('a new player starts with the research of data/economy.json and only the first scenario and type', () {
    expect(p.research, 6);
    expect(p.isScenarioUnlocked('s1_first_signal'), isTrue);
    expect(p.isScenarioUnlocked('s2_open_weights'), isFalse);
    expect(p.isAiTypeUnlocked('chat'), isTrue);
    expect(p.isAiTypeUnlocked('finance'), isFalse);
    expect(p.rescuerUnlocked, isFalse);
  });

  test('a win pays 3 research, a loss 1; the first win opens the rescuer', () {
    final lost = p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'normal', won: false);
    expect(lost.research, 1);
    expect(lost.unlocked, isEmpty);
    expect(p.research, 7);
    final won = p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'hard', won: true);
    expect(won.research, 3);
    expect(won.unlocked, contains('role:rescuer'));
    expect(p.rescuerUnlocked, isTrue);
    expect(p.totalWins, 1);
  });

  test('a win on Normal with a type opens the next type; on Hard it does not', () {
    p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'hard', won: true);
    expect(p.isAiTypeUnlocked('finance'), isFalse);
    final r = p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'normal', won: true);
    expect(r.unlocked, contains('type:finance'));
    expect(p.isAiTypeUnlocked('finance'), isTrue);
    // a trial type that is not the player's own does not unlock anything past the order
    final again = p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'normal', won: true);
    expect(again.unlocked, isNot(contains('type:finance')));
  });

  test('winning a scenario opens the next one in order', () {
    final r = p.recordMatchResult(role: 'rescuer', scenarioId: 's1_first_signal', difficulty: 'normal', won: true);
    expect(r.unlocked, contains('scenario:s2_open_weights'));
    expect(p.isScenarioUnlocked('s2_open_weights'), isTrue);
    expect(p.isScenarioUnlocked('s3_brownout'), isFalse);
    expect(p.hasWon('scenario:s1_first_signal', 'normal'), isTrue);
  });

  test('three ads unlock a thing and the bar resets; two ads only fill the bar', () {
    expect(p.adUnlockRequired, 3);
    expect(p.addAdUnlock('type:finance'), isFalse);
    expect(p.addAdUnlock('type:finance'), isFalse);
    expect(p.adUnlockProgress('type:finance'), 2);
    expect(p.isAiTypeUnlocked('finance'), isFalse);
    expect(p.adUnlockProgress('scenario:s2_open_weights'), 0, reason: 'each thing has its own bar');
    expect(p.addAdUnlock('type:finance'), isTrue);
    expect(p.isAiTypeUnlocked('finance'), isTrue);
    expect(p.adUnlockProgress('type:finance'), 0);
    p.addAdUnlock('role:rescuer');
    p.addAdUnlock('role:rescuer');
    p.addAdUnlock('role:rescuer');
    expect(p.rescuerUnlocked, isTrue);
  });

  test('the lab: pay research, wait two real hours, one research at a time, an ad finishes it', () {
    final t0 = DateTime(2026, 5, 1, 9);
    expect(p.startLabResearch('lab_l1', 6, now: t0), isTrue);
    expect(p.research, 0);
    expect(p.labResearchOption, 'lab_l1');
    expect(p.labResearchLeft(now: t0.add(const Duration(minutes: 30))), const Duration(minutes: 90));
    expect(p.startLabResearch('lab_l2', 6, now: t0), isFalse, reason: 'busy (and poor)');
    expect(p.collectLabResearch(now: t0.add(const Duration(hours: 1, minutes: 59))), isNull);
    expect(p.isLabOptionOwned('lab_l1'), isFalse);
    expect(p.collectLabResearch(now: t0.add(const Duration(hours: 2))), 'lab_l1');
    expect(p.isLabOptionOwned('lab_l1'), isTrue);
    expect(p.labResearchOption, isNull);

    p.grantResearch(20, reason: 'test');
    expect(p.startLabResearch('lab_l1', 6, now: t0), isFalse, reason: 'already owned');
    expect(p.startLabResearch('lab_l2', 10, now: t0), isTrue);
    expect(p.finishLabResearchByAd(), 'lab_l2');
    expect(p.isLabOptionOwned('lab_l2'), isTrue);
    expect(p.finishLabResearchByAd(), isNull);
  });

  test('a research that finished while the app was closed is collected at the next look', () async {
    final t0 = DateTime(2026, 5, 1, 9);
    p.startLabResearch('lab_l1', 6, now: t0);
    await p.save();
    p.resetForTests();
    await p.init();
    expect(p.labResearchOption, 'lab_l1');
    expect(p.collectLabResearch(now: t0.add(const Duration(hours: 3))), 'lab_l1');
  });

  test('the daily gift: once a day, +3 research', () {
    final t0 = DateTime(2026, 5, 1, 9);
    expect(p.giftAvailable(now: t0), isTrue);
    expect(p.claimGift(now: t0), 3);
    expect(p.research, 9);
    expect(p.giftAvailable(now: t0), isFalse);
    expect(p.claimGift(now: t0), 0);
    expect(p.giftAvailable(now: t0.add(const Duration(days: 1))), isTrue);
  });

  test('the energy through the service: consume, refill, and it is saved', () async {
    final t0 = DateTime(2026, 5, 1, 9);
    p.energy.markFirstRun(t0.subtract(const Duration(days: 3))); // the free day is over
    expect(p.consumeEnergy(now: t0), isTrue);
    expect(p.energy.current(t0), 2);
    expect(p.refillEnergy(now: t0), isTrue);
    expect(p.energy.current(t0), 3);
    p.consumeEnergy(now: t0);
    await p.save();
    p.resetForTests();
    await p.init();
    expect(p.energy.current(t0), 2);
  });

  test('the daily rewarded-ad budget (16) is counted for menu ads too', () {
    expect(p.dailyAdsLeft(), 16);
    for (var i = 0; i < 16; i++) {
      p.countRewardedToday();
    }
    expect(p.dailyAdsLeft(), 0);
  });
}

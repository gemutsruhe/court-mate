import 'package:court_mate/src/features/session/domain/matchmaking_service.dart';
import 'package:court_mate/src/features/session/domain/session_models.dart';
import 'package:court_mate/src/features/session/presentation/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MatchmakingService', () {
    test('creates full draft matches for available courts', () {
      const service = MatchmakingService();
      final state = SessionState.initial();

      final result = service.generate(state);

      expect(result.proposals, hasLength(2));
      expect(result.usedPlayerIds, hasLength(8));
      expect(result.proposals.every((proposal) => proposal.isFull), isTrue);
      expect(
        result.proposals.every(
          (proposal) => proposal.creationMode == MatchCreationMode.automatic,
        ),
        isTrue,
      );
    });

    test('keeps team tier distributions balanced when possible', () {
      const service = MatchmakingService();
      final state = SessionState.initial().copyWith(
        courts: [CourtAssignment.empty(1)],
      );

      final result = service.generate(state);
      final proposal = result.proposals.single;

      expect(_tierIds(proposal.teamA, state), _tierIds(proposal.teamB, state));
    });

    test('does not use players that are not in the queue', () {
      const service = MatchmakingService();
      final state = SessionState.initial().copyWith(
        queueIds: const ['member_1', 'member_2', 'member_3'],
        restingIds: const ['member_4'],
        courts: [CourtAssignment.empty(1)],
      );

      final result = service.generate(state);

      expect(result.proposals, isEmpty);
      expect(result.message, 'Need at least 4 queued players.');
    });
  });

  group('SessionController', () {
    test('moves a player from queue to court slot', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(sessionControllerProvider.notifier);

      controller.assignToCourt(
        memberId: 'member_1',
        courtId: 'court_1',
        side: TeamSide.a,
        slotIndex: 0,
      );
      final state = container.read(sessionControllerProvider);

      expect(state.queueIds, isNot(contains('member_1')));
      expect(state.courts.first.teamA.first, 'member_1');
      expect(state.courts.first.status, CourtStatus.draft);
    });

    test('returns started court players to the next queue', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(sessionControllerProvider.notifier);
      const playerIds = ['member_1', 'member_2', 'member_3', 'member_4'];

      _assignDoublesCourt(controller, 'court_1', playerIds);
      controller.startCourt('court_1');
      final state = container.read(sessionControllerProvider);

      expect(state.courts.first.status, CourtStatus.playing);
      expect(state.queueIds, containsAll(playerIds));
      expect(state.locationLabelFor(playerIds.first), 'Court 1');
    });

    test('drafts current court players for the next available court', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(sessionControllerProvider.notifier);
      const playerIds = ['member_1', 'member_2', 'member_3', 'member_4'];

      _assignDoublesCourt(controller, 'court_1', playerIds);
      controller.startCourt('court_1');
      for (final memberId in ['member_5', 'member_6', 'member_7', 'member_8']) {
        controller.moveToRest(memberId);
      }
      controller.autoSuggest();
      var state = container.read(sessionControllerProvider);

      expect(state.courts.first.status, CourtStatus.playing);
      expect(state.courts.first.playerIds, containsAll(playerIds));
      expect(state.courts[1].status, CourtStatus.draft);
      expect(state.courts[1].playerIds, containsAll(playerIds));
      expect(state.locationLabelFor(playerIds.first), 'Court 1 / Draft 2');

      controller.completeCourt('court_1');
      state = container.read(sessionControllerProvider);

      expect(state.completedMatches, hasLength(1));
      expect(state.courts.first.status, CourtStatus.empty);
      expect(state.courts[1].status, CourtStatus.draft);
      for (final memberId in playerIds) {
        expect(state.queueIds, isNot(contains(memberId)));
      }
    });

    test('drafts a next match when every court is playing', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(sessionControllerProvider.notifier);

      _assignDoublesCourt(controller, 'court_1', const [
        'member_1',
        'member_2',
        'member_3',
        'member_4',
      ]);
      controller.startCourt('court_1');
      _assignDoublesCourt(controller, 'court_2', const [
        'member_5',
        'member_6',
        'member_7',
        'member_8',
      ]);
      controller.startCourt('court_2');
      controller.autoSuggest();
      var state = container.read(sessionControllerProvider);
      final nextMatch = state.nextMatches.single;
      final nextMatchPlayerId = nextMatch.playerIds.first;

      expect(
        state.courts.every((court) => court.status == CourtStatus.playing),
        isTrue,
      );
      expect(nextMatch.status, CourtStatus.draft);
      expect(nextMatch.isFull, isTrue);
      expect(state.locationLabelFor(nextMatchPlayerId), contains('Next Match'));

      controller.completeCourt('court_1');
      controller.startCourt(nextMatch.id);
      state = container.read(sessionControllerProvider);

      expect(state.completedMatches, hasLength(1));
      expect(state.courts.first.status, CourtStatus.playing);
      expect(state.courts.first.playerIds, containsAll(nextMatch.playerIds));
      expect(state.nextMatches.single.hasPlayers, isFalse);
    });

    test('records a completed playing court and returns players to queue', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(sessionControllerProvider.notifier);

      controller.autoSuggest();
      final suggestedCourtId = container
          .read(sessionControllerProvider)
          .courts
          .first
          .id;
      controller.startCourt(suggestedCourtId);
      controller.completeCourt(suggestedCourtId);
      final state = container.read(sessionControllerProvider);

      expect(state.completedMatches, hasLength(1));
      expect(state.courts.first.status, CourtStatus.empty);
      expect(
        state.queueIds,
        containsAll(state.completedMatches.single.playerIds),
      );
    });

    test('supports custom tier order and guards tiers in use', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(sessionControllerProvider.notifier);

      controller.addTier();
      var state = container.read(sessionControllerProvider);
      final addedTier = state.tiers.last;

      controller.renameTier(addedTier.id, 'Elite');
      controller.moveTier(addedTier.id, -1);
      controller.removeTier('tier_1');
      state = container.read(sessionControllerProvider);

      expect(state.tiers.any((tier) => tier.name == 'Elite'), isTrue);
      expect(state.tiers.firstWhere((tier) => tier.name == 'Elite').rank, 4);
      expect(state.tiers.any((tier) => tier.id == 'tier_1'), isTrue);
      expect(state.lastMessage, 'Move members before deleting this tier.');
    });
  });
}

void _assignDoublesCourt(
  SessionController controller,
  String courtId,
  List<String> playerIds,
) {
  controller.assignToCourt(
    memberId: playerIds[0],
    courtId: courtId,
    side: TeamSide.a,
    slotIndex: 0,
  );
  controller.assignToCourt(
    memberId: playerIds[1],
    courtId: courtId,
    side: TeamSide.a,
    slotIndex: 1,
  );
  controller.assignToCourt(
    memberId: playerIds[2],
    courtId: courtId,
    side: TeamSide.b,
    slotIndex: 0,
  );
  controller.assignToCourt(
    memberId: playerIds[3],
    courtId: courtId,
    side: TeamSide.b,
    slotIndex: 1,
  );
}

List<String> _tierIds(List<String?> playerIds, SessionState state) {
  return playerIds
      .whereType<String>()
      .map((id) => state.members[id]!.tierId)
      .toList()
    ..sort();
}

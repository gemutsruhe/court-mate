import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/matchmaking_service.dart';
import '../domain/session_models.dart';

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);

class SessionController extends Notifier<SessionState> {
  final MatchmakingService _matchmakingService = const MatchmakingService();

  @override
  SessionState build() {
    return SessionState.initial();
  }

  void addMember({
    required String name,
    required MemberGender gender,
    required String tierId,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      state = state.copyWith(lastMessage: 'Member name is required.');
      return;
    }

    final member = Member(
      id: 'member_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmedName,
      gender: gender,
      tierId: tierId,
    );
    state = state.copyWith(
      members: {...state.members, member.id: member},
      queueIds: [...state.queueIds, member.id],
      lastMessage: 'Added ${member.name} to the queue.',
    );
  }

  void setCourtCount(int count) {
    final nextCount = count.clamp(1, 8);
    final occupiedCourts = state.courts.where((court) => court.hasPlayers);
    if (nextCount < occupiedCourts.length) {
      state = state.copyWith(
        lastMessage: 'Clear occupied courts before reducing court count.',
      );
      return;
    }

    final courts = <CourtAssignment>[];
    for (var index = 0; index < nextCount; index += 1) {
      courts.add(
        index < state.courts.length
            ? state.courts[index].copyWith(number: index + 1)
            : CourtAssignment.empty(index + 1),
      );
    }

    state = state.copyWith(
      courts: courts,
      lastMessage: 'Court count set to $nextCount.',
    );
  }

  void addTier() {
    final nextRank = state.tiers.length + 1;
    final tier = TierDefinition(
      id: 'tier_${DateTime.now().microsecondsSinceEpoch}',
      name: '$nextRank Tier',
      rank: nextRank,
    );

    state = state.copyWith(
      tiers: [...state.tiers, tier],
      lastMessage: 'Added ${tier.name}.',
    );
  }

  void renameTier(String tierId, String name) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      state = state.copyWith(lastMessage: 'Tier name is required.');
      return;
    }

    state = state.copyWith(
      tiers: [
        for (final tier in state.tiers)
          if (tier.id == tierId) tier.copyWith(name: trimmedName) else tier,
      ],
      lastMessage: 'Tier renamed to $trimmedName.',
    );
  }

  void moveTier(String tierId, int direction) {
    final tiers = [...state.tiers]..sort((a, b) => a.rank.compareTo(b.rank));
    final index = tiers.indexWhere((tier) => tier.id == tierId);
    final nextIndex = index + direction;
    if (index == -1 || nextIndex < 0 || nextIndex >= tiers.length) {
      return;
    }

    final tier = tiers.removeAt(index);
    tiers.insert(nextIndex, tier);

    state = state.copyWith(
      tiers: _normalizeTierRanks(tiers),
      lastMessage: '${tier.name} order updated.',
    );
  }

  void removeTier(String tierId) {
    if (state.tiers.length == 1) {
      state = state.copyWith(lastMessage: 'At least one tier is required.');
      return;
    }
    final isInUse = state.members.values.any(
      (member) => member.tierId == tierId,
    );
    if (isInUse) {
      state = state.copyWith(
        lastMessage: 'Move members before deleting this tier.',
      );
      return;
    }

    final removedTier = state.tiers.firstWhere((tier) => tier.id == tierId);
    state = state.copyWith(
      tiers: _normalizeTierRanks(
        state.tiers.where((tier) => tier.id != tierId).toList(),
      ),
      lastMessage: '${removedTier.name} deleted.',
    );
  }

  void moveToQueue(String memberId) {
    final cleared = _removeMemberFromActiveAreas(state, memberId);
    state = cleared.copyWith(
      queueIds: _appendUnique(cleared.queueIds, memberId),
      restingIds: cleared.restingIds.where((id) => id != memberId).toList(),
      lastMessage: '${_memberName(memberId)} moved to queue.',
    );
  }

  void moveToRest(String memberId) {
    final cleared = _removeMemberFromActiveAreas(state, memberId);
    state = cleared.copyWith(
      queueIds: cleared.queueIds.where((id) => id != memberId).toList(),
      restingIds: _appendUnique(cleared.restingIds, memberId),
      lastMessage: '${_memberName(memberId)} moved to rest.',
    );
  }

  void assignToCourt({
    required String memberId,
    required String courtId,
    required TeamSide side,
    required int slotIndex,
  }) {
    final baseState = _removeMemberFromActiveAreas(state, memberId);
    final courtIndex = baseState.courts.indexWhere(
      (court) => court.id == courtId,
    );
    if (courtIndex == -1) {
      state = baseState.copyWith(lastMessage: 'Court not found.');
      return;
    }

    final court = baseState.courts[courtIndex];
    final displacedMemberId = court.playerAt(side, slotIndex);
    final updatedCourt = court.placePlayer(
      memberId: memberId,
      side: side,
      slotIndex: slotIndex,
    );
    final courts = [...baseState.courts];
    courts[courtIndex] = updatedCourt;
    final queueIds = displacedMemberId == null
        ? baseState.queueIds
        : _appendUnique(baseState.queueIds, displacedMemberId);

    state = baseState.copyWith(
      queueIds: queueIds,
      courts: courts,
      lastMessage:
          '${_memberName(memberId)} assigned to Court ${court.number}.',
    );
  }

  void clearCourt(String courtId) {
    final courtIndex = state.courts.indexWhere((court) => court.id == courtId);
    if (courtIndex == -1) {
      state = state.copyWith(lastMessage: 'Court not found.');
      return;
    }

    final court = state.courts[courtIndex];
    final courts = [...state.courts];
    courts[courtIndex] = CourtAssignment.empty(court.number);

    state = state.copyWith(
      courts: courts,
      queueIds: _appendAllUnique(state.queueIds, court.playerIds),
      lastMessage: 'Court ${court.number} cleared.',
    );
  }

  void startCourt(String courtId) {
    final courtIndex = state.courts.indexWhere((court) => court.id == courtId);
    if (courtIndex == -1) {
      state = state.copyWith(lastMessage: 'Court not found.');
      return;
    }

    final court = state.courts[courtIndex];
    if (!court.isFull) {
      state = state.copyWith(
        lastMessage: 'Court ${court.number} needs 4 players.',
      );
      return;
    }

    final courts = [...state.courts];
    courts[courtIndex] = court.markPlaying();
    state = state.copyWith(
      courts: courts,
      lastMessage: 'Court ${court.number} started.',
    );
  }

  void completeCourt(String courtId) {
    final courtIndex = state.courts.indexWhere((court) => court.id == courtId);
    if (courtIndex == -1) {
      state = state.copyWith(lastMessage: 'Court not found.');
      return;
    }

    final court = state.courts[courtIndex];
    if (court.status != CourtStatus.playing || !court.isFull) {
      state = state.copyWith(
        lastMessage: 'Only a full playing court can be completed.',
      );
      return;
    }

    final now = DateTime.now();
    final record = MatchRecord(
      id: 'match_${state.completedMatches.length + 1}',
      courtNumber: court.number,
      teamA: court.teamA.whereType<String>().toList(growable: false),
      teamB: court.teamB.whereType<String>().toList(growable: false),
      creationMode: court.creationMode,
      createdAt: now,
      completedAt: now,
      hadRelaxedTierBalance:
          court.note?.contains('tier balance relaxed') ?? false,
    );
    final courts = [...state.courts];
    courts[courtIndex] = CourtAssignment.empty(court.number);
    final waitCounts = _incrementWaitCounts(
      queueIds: state.queueIds,
      previousWaitCounts: state.waitCounts,
    );

    state = state.copyWith(
      courts: courts,
      completedMatches: [...state.completedMatches, record],
      queueIds: _appendAllUnique(state.queueIds, record.playerIds),
      waitCounts: {
        ...waitCounts,
        for (final playerId in record.playerIds) playerId: 0,
      },
      lastMessage: 'Court ${court.number} completed and recorded.',
    );
  }

  void autoSuggest() {
    final clearedState = _clearDraftCourts(state);
    final result = _matchmakingService.generate(clearedState);
    final proposalByCourtId = {
      for (final proposal in result.proposals) proposal.id: proposal,
    };
    final courts = [
      for (final court in clearedState.courts)
        if (proposalByCourtId.containsKey(court.id))
          proposalByCourtId[court.id]!
        else
          court,
    ];

    state = clearedState.copyWith(
      courts: courts,
      queueIds: clearedState.queueIds
          .where((id) => !result.usedPlayerIds.contains(id))
          .toList(),
      lastMessage: result.message,
    );
  }

  void clearDrafts() {
    state = _clearDraftCourts(
      state,
    ).copyWith(lastMessage: 'Draft courts returned to the queue.');
  }

  SessionState _clearDraftCourts(SessionState source) {
    final returnedPlayerIds = <String>[];
    final courts = <CourtAssignment>[];
    for (final court in source.courts) {
      if (court.status == CourtStatus.playing) {
        courts.add(court);
      } else {
        returnedPlayerIds.addAll(court.playerIds);
        courts.add(CourtAssignment.empty(court.number));
      }
    }

    return source.copyWith(
      courts: courts,
      queueIds: _appendAllUnique(source.queueIds, returnedPlayerIds),
    );
  }

  SessionState _removeMemberFromActiveAreas(
    SessionState source,
    String memberId,
  ) {
    return source.copyWith(
      queueIds: source.queueIds.where((id) => id != memberId).toList(),
      restingIds: source.restingIds.where((id) => id != memberId).toList(),
      courts: [for (final court in source.courts) court.removePlayer(memberId)],
    );
  }

  Map<String, int> _incrementWaitCounts({
    required List<String> queueIds,
    required Map<String, int> previousWaitCounts,
  }) {
    final waitCounts = {...previousWaitCounts};
    for (final memberId in queueIds) {
      waitCounts[memberId] = (waitCounts[memberId] ?? 0) + 1;
    }
    return waitCounts;
  }

  List<String> _appendUnique(List<String> values, String value) {
    if (values.contains(value)) {
      return values;
    }
    return [...values, value];
  }

  List<String> _appendAllUnique(List<String> values, Iterable<String> next) {
    final result = [...values];
    for (final value in next) {
      if (!result.contains(value)) {
        result.add(value);
      }
    }
    return result;
  }

  String _memberName(String memberId) {
    return state.members[memberId]?.name ?? 'Member';
  }

  List<TierDefinition> _normalizeTierRanks(List<TierDefinition> tiers) {
    return [
      for (var index = 0; index < tiers.length; index += 1)
        tiers[index].copyWith(rank: index + 1),
    ];
  }
}

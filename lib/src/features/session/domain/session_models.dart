enum MemberGender { male, female }

extension MemberGenderLabel on MemberGender {
  String get label {
    return switch (this) {
      MemberGender.male => 'Male',
      MemberGender.female => 'Female',
    };
  }

  String get shortLabel {
    return switch (this) {
      MemberGender.male => 'M',
      MemberGender.female => 'F',
    };
  }
}

class TierDefinition {
  const TierDefinition({
    required this.id,
    required this.name,
    required this.rank,
  });

  final String id;
  final String name;
  final int rank;

  TierDefinition copyWith({String? id, String? name, int? rank}) {
    return TierDefinition(
      id: id ?? this.id,
      name: name ?? this.name,
      rank: rank ?? this.rank,
    );
  }
}

class Member {
  const Member({
    required this.id,
    required this.name,
    required this.gender,
    required this.tierId,
    this.joinedAtStartedMatchCount = 0,
    this.isActive = true,
  });

  final String id;
  final String name;
  final MemberGender gender;
  final String tierId;
  final int joinedAtStartedMatchCount;
  final bool isActive;

  Member copyWith({
    String? id,
    String? name,
    MemberGender? gender,
    String? tierId,
    int? joinedAtStartedMatchCount,
    bool? isActive,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      tierId: tierId ?? this.tierId,
      joinedAtStartedMatchCount:
          joinedAtStartedMatchCount ?? this.joinedAtStartedMatchCount,
      isActive: isActive ?? this.isActive,
    );
  }
}

enum TeamSide { a, b }

extension TeamSideLabel on TeamSide {
  String get label {
    return switch (this) {
      TeamSide.a => 'Team A',
      TeamSide.b => 'Team B',
    };
  }
}

enum CourtStatus { empty, draft, playing }

extension CourtStatusLabel on CourtStatus {
  String get label {
    return switch (this) {
      CourtStatus.empty => 'Empty',
      CourtStatus.draft => 'Draft',
      CourtStatus.playing => 'Playing',
    };
  }
}

enum MatchCreationMode { manual, automatic }

extension MatchCreationModeLabel on MatchCreationMode {
  String get label {
    return switch (this) {
      MatchCreationMode.manual => 'Manual',
      MatchCreationMode.automatic => 'Auto',
    };
  }
}

class CourtAssignment {
  const CourtAssignment({
    required this.id,
    required this.number,
    required this.teamA,
    required this.teamB,
    this.status = CourtStatus.empty,
    this.creationMode = MatchCreationMode.manual,
    this.note,
  });

  factory CourtAssignment.empty(int number) {
    return CourtAssignment(
      id: 'court_$number',
      number: number,
      teamA: const [null, null],
      teamB: const [null, null],
    );
  }

  factory CourtAssignment.nextMatch(int number) {
    return CourtAssignment(
      id: 'next_match_$number',
      number: number,
      teamA: const [null, null],
      teamB: const [null, null],
    );
  }

  final String id;
  final int number;
  final List<String?> teamA;
  final List<String?> teamB;
  final CourtStatus status;
  final MatchCreationMode creationMode;
  final String? note;

  bool get isNextMatch {
    return id.startsWith('next_match_');
  }

  String get displayLabel {
    if (isNextMatch) {
      return number == 1 ? 'Next Match' : 'Next Match $number';
    }
    return 'Court $number';
  }

  bool get isFull {
    return !teamA.contains(null) && !teamB.contains(null);
  }

  bool get hasPlayers {
    return playerIds.isNotEmpty;
  }

  List<String> get playerIds {
    return [...teamA.whereType<String>(), ...teamB.whereType<String>()];
  }

  bool containsPlayer(String memberId) {
    return playerIds.contains(memberId);
  }

  String? playerAt(TeamSide side, int index) {
    return switch (side) {
      TeamSide.a => teamA[index],
      TeamSide.b => teamB[index],
    };
  }

  CourtAssignment copyWith({
    int? number,
    List<String?>? teamA,
    List<String?>? teamB,
    CourtStatus? status,
    MatchCreationMode? creationMode,
    String? note,
    bool clearNote = false,
  }) {
    return CourtAssignment(
      id: id,
      number: number ?? this.number,
      teamA: List.unmodifiable(teamA ?? this.teamA),
      teamB: List.unmodifiable(teamB ?? this.teamB),
      status: status ?? this.status,
      creationMode: creationMode ?? this.creationMode,
      note: clearNote ? null : note ?? this.note,
    );
  }

  CourtAssignment removePlayer(String memberId) {
    final nextTeamA = teamA
        .map((playerId) => playerId == memberId ? null : playerId)
        .toList(growable: false);
    final nextTeamB = teamB
        .map((playerId) => playerId == memberId ? null : playerId)
        .toList(growable: false);
    final nextStatus = [...nextTeamA, ...nextTeamB].whereType<String>().isEmpty
        ? CourtStatus.empty
        : status;

    return copyWith(
      teamA: nextTeamA,
      teamB: nextTeamB,
      status: nextStatus,
      clearNote: nextStatus == CourtStatus.empty,
    );
  }

  CourtAssignment placePlayer({
    required String memberId,
    required TeamSide side,
    required int slotIndex,
    MatchCreationMode creationMode = MatchCreationMode.manual,
  }) {
    final nextTeamA = List<String?>.from(teamA);
    final nextTeamB = List<String?>.from(teamB);

    switch (side) {
      case TeamSide.a:
        nextTeamA[slotIndex] = memberId;
      case TeamSide.b:
        nextTeamB[slotIndex] = memberId;
    }

    return copyWith(
      teamA: nextTeamA,
      teamB: nextTeamB,
      status: status == CourtStatus.playing ? status : CourtStatus.draft,
      creationMode: creationMode,
      clearNote: true,
    );
  }

  CourtAssignment markPlaying() {
    return copyWith(status: CourtStatus.playing);
  }
}

class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.courtNumber,
    required this.teamA,
    required this.teamB,
    required this.creationMode,
    required this.createdAt,
    required this.completedAt,
    required this.hadRelaxedTierBalance,
  });

  final String id;
  final int courtNumber;
  final List<String> teamA;
  final List<String> teamB;
  final MatchCreationMode creationMode;
  final DateTime createdAt;
  final DateTime completedAt;
  final bool hadRelaxedTierBalance;

  List<String> get playerIds {
    return [...teamA, ...teamB];
  }
}

class SessionState {
  const SessionState({
    required this.clubName,
    required this.shareCode,
    required this.startedMatchCount,
    required this.tiers,
    required this.members,
    required this.queueIds,
    required this.restingIds,
    required this.courts,
    required this.nextMatches,
    required this.completedMatches,
    required this.gameEntryCounts,
    required this.waitCounts,
    this.lastMessage,
  });

  factory SessionState.initial() {
    const tiers = [
      TierDefinition(id: 'tier_1', name: '1 Tier', rank: 1),
      TierDefinition(id: 'tier_2', name: '2 Tier', rank: 2),
      TierDefinition(id: 'tier_3', name: '3 Tier', rank: 3),
      TierDefinition(id: 'tier_4', name: '4 Tier', rank: 4),
    ];

    const members = [
      Member(
        id: 'member_1',
        name: 'Min Jun',
        gender: MemberGender.male,
        tierId: 'tier_1',
      ),
      Member(
        id: 'member_2',
        name: 'Seo Yeon',
        gender: MemberGender.female,
        tierId: 'tier_1',
      ),
      Member(
        id: 'member_3',
        name: 'Ji Hoon',
        gender: MemberGender.male,
        tierId: 'tier_2',
      ),
      Member(
        id: 'member_4',
        name: 'Ha Rin',
        gender: MemberGender.female,
        tierId: 'tier_2',
      ),
      Member(
        id: 'member_5',
        name: 'Do Yoon',
        gender: MemberGender.male,
        tierId: 'tier_3',
      ),
      Member(
        id: 'member_6',
        name: 'Yu Jin',
        gender: MemberGender.female,
        tierId: 'tier_3',
      ),
      Member(
        id: 'member_7',
        name: 'Jae Won',
        gender: MemberGender.male,
        tierId: 'tier_4',
      ),
      Member(
        id: 'member_8',
        name: 'Na Eun',
        gender: MemberGender.female,
        tierId: 'tier_4',
      ),
    ];

    return SessionState(
      clubName: 'Court Mate Club',
      shareCode: 'COURT24',
      startedMatchCount: 0,
      tiers: tiers,
      members: {for (final member in members) member.id: member},
      queueIds: [for (final member in members) member.id],
      restingIds: const [],
      courts: [CourtAssignment.empty(1), CourtAssignment.empty(2)],
      nextMatches: [CourtAssignment.nextMatch(1)],
      completedMatches: const [],
      gameEntryCounts: const {},
      waitCounts: const {},
    );
  }

  final String clubName;
  final String shareCode;
  final int startedMatchCount;
  final List<TierDefinition> tiers;
  final Map<String, Member> members;
  final List<String> queueIds;
  final List<String> restingIds;
  final List<CourtAssignment> courts;
  final List<CourtAssignment> nextMatches;
  final List<MatchRecord> completedMatches;
  final Map<String, int> gameEntryCounts;
  final Map<String, int> waitCounts;
  final String? lastMessage;

  List<Member> get queueMembers {
    return queueIds.map((id) => members[id]).whereType<Member>().toList();
  }

  List<Member> get restingMembers {
    return restingIds.map((id) => members[id]).whereType<Member>().toList();
  }

  int get activeCourtCount {
    return courts.where((court) => court.status == CourtStatus.playing).length;
  }

  int get playableMemberCount {
    return queueIds.where((id) => members[id]?.isActive ?? false).length;
  }

  int gameEntriesFor(String memberId) {
    return gameEntryCounts[memberId] ?? 0;
  }

  int eligibleGamesFor(String memberId) {
    final member = members[memberId];
    if (member == null) {
      return 0;
    }
    final eligibleGames = startedMatchCount - member.joinedAtStartedMatchCount;
    return eligibleGames < 0 ? 0 : eligibleGames;
  }

  int pendingDraftEntriesFor(String memberId) {
    return [...courts, ...nextMatches].where((assignment) {
      return assignment.status == CourtStatus.draft &&
          assignment.containsPlayer(memberId);
    }).length;
  }

  FairnessProfile fairnessProfileFor(
    String memberId, {
    bool includeDrafts = false,
  }) {
    final pendingDraftEntries = includeDrafts
        ? pendingDraftEntriesFor(memberId)
        : 0;
    final gameEntries = gameEntriesFor(memberId);
    final eligibleGames = eligibleGamesFor(memberId);
    final projectedGameEntries = gameEntries + pendingDraftEntries;
    final projectedEligibleGames = eligibleGames + pendingDraftEntries;
    final waitCount = waitCounts[memberId] ?? 0;
    final rateScore = projectedEligibleGames == 0
        ? 0
        : (projectedGameEntries * 100) ~/ projectedEligibleGames;

    return FairnessProfile(
      gameEntries: gameEntries,
      eligibleGames: eligibleGames,
      projectedGameEntries: projectedGameEntries,
      projectedEligibleGames: projectedEligibleGames,
      pendingDraftEntries: pendingDraftEntries,
      waitCount: waitCount,
      priorityScore: rateScore + (projectedGameEntries * 8) - (waitCount * 35),
    );
  }

  int fairnessPriorityScoreFor(String memberId, {bool includeDrafts = false}) {
    return fairnessProfileFor(
      memberId,
      includeDrafts: includeDrafts,
    ).priorityScore;
  }

  int compareFairnessPriority(
    String memberAId,
    String memberBId, {
    bool includeDrafts = false,
  }) {
    final profileA = fairnessProfileFor(
      memberAId,
      includeDrafts: includeDrafts,
    );
    final profileB = fairnessProfileFor(
      memberBId,
      includeDrafts: includeDrafts,
    );
    final priorityComparison = profileA.priorityScore.compareTo(
      profileB.priorityScore,
    );
    if (priorityComparison != 0) {
      return priorityComparison;
    }

    final waitComparison = profileB.waitCount.compareTo(profileA.waitCount);
    if (waitComparison != 0) {
      return waitComparison;
    }

    final entryComparison = profileA.projectedGameEntries.compareTo(
      profileB.projectedGameEntries,
    );
    if (entryComparison != 0) {
      return entryComparison;
    }

    final queueComparison = _queuePosition(
      memberAId,
    ).compareTo(_queuePosition(memberBId));
    if (queueComparison != 0) {
      return queueComparison;
    }

    final memberAName = members[memberAId]?.name ?? memberAId;
    final memberBName = members[memberBId]?.name ?? memberBId;
    return memberAName.compareTo(memberBName);
  }

  List<String> prioritySortedMemberIds(
    Iterable<String> memberIds, {
    bool includeDrafts = false,
  }) {
    return memberIds.toList(growable: false)..sort(
      (memberAId, memberBId) => compareFairnessPriority(
        memberAId,
        memberBId,
        includeDrafts: includeDrafts,
      ),
    );
  }

  List<TierDefinition> prioritySortedQueueTiers() {
    return tiers.where((tier) => _queueIdsForTier(tier.id).isNotEmpty).toList()
      ..sort((tierA, tierB) {
        final priorityComparison = _tierPriorityScore(
          tierA.id,
        ).compareTo(_tierPriorityScore(tierB.id));
        if (priorityComparison != 0) {
          return priorityComparison;
        }
        return tierA.rank.compareTo(tierB.rank);
      });
  }

  List<String> prioritySortedQueueIdsForTier(String tierId) {
    return prioritySortedMemberIds(_queueIdsForTier(tierId));
  }

  TierDefinition tierFor(String tierId) {
    return tiers.firstWhere(
      (tier) => tier.id == tierId,
      orElse: () => tiers.last,
    );
  }

  String tierLabelFor(Member member) {
    return tierFor(member.tierId).name;
  }

  String locationLabelFor(String memberId) {
    final playingCourt = courts.where(
      (court) =>
          court.status == CourtStatus.playing && court.containsPlayer(memberId),
    );
    final draftCourt = courts.where(
      (court) =>
          court.status == CourtStatus.draft && court.containsPlayer(memberId),
    );
    final nextMatch = nextMatches.where(
      (match) => match.containsPlayer(memberId),
    );

    if (playingCourt.isNotEmpty) {
      final currentLabel = 'Court ${playingCourt.first.number}';
      if (nextMatch.isNotEmpty) {
        return '$currentLabel / ${nextMatch.first.displayLabel}';
      }
      if (draftCourt.isNotEmpty) {
        return '$currentLabel / Draft ${draftCourt.first.number}';
      }
      if (queueIds.contains(memberId)) {
        return currentLabel;
      }
      if (restingIds.contains(memberId)) {
        return '$currentLabel / Rest';
      }
      return currentLabel;
    }
    if (draftCourt.isNotEmpty) {
      return 'Draft ${draftCourt.first.number}';
    }
    if (nextMatch.isNotEmpty) {
      return nextMatch.first.displayLabel;
    }
    if (queueIds.contains(memberId)) {
      return 'Queue';
    }
    if (restingIds.contains(memberId)) {
      return 'Rest';
    }
    return 'Away';
  }

  SessionState copyWith({
    String? clubName,
    String? shareCode,
    int? startedMatchCount,
    List<TierDefinition>? tiers,
    Map<String, Member>? members,
    List<String>? queueIds,
    List<String>? restingIds,
    List<CourtAssignment>? courts,
    List<CourtAssignment>? nextMatches,
    List<MatchRecord>? completedMatches,
    Map<String, int>? gameEntryCounts,
    Map<String, int>? waitCounts,
    String? lastMessage,
    bool clearMessage = false,
  }) {
    return SessionState(
      clubName: clubName ?? this.clubName,
      shareCode: shareCode ?? this.shareCode,
      startedMatchCount: startedMatchCount ?? this.startedMatchCount,
      tiers: List.unmodifiable(tiers ?? this.tiers),
      members: Map.unmodifiable(members ?? this.members),
      queueIds: List.unmodifiable(queueIds ?? this.queueIds),
      restingIds: List.unmodifiable(restingIds ?? this.restingIds),
      courts: List.unmodifiable(courts ?? this.courts),
      nextMatches: List.unmodifiable(nextMatches ?? this.nextMatches),
      completedMatches: List.unmodifiable(
        completedMatches ?? this.completedMatches,
      ),
      gameEntryCounts: Map.unmodifiable(
        gameEntryCounts ?? this.gameEntryCounts,
      ),
      waitCounts: Map.unmodifiable(waitCounts ?? this.waitCounts),
      lastMessage: clearMessage ? null : lastMessage ?? this.lastMessage,
    );
  }

  List<String> _queueIdsForTier(String tierId) {
    return queueIds
        .where((memberId) => members[memberId]?.tierId == tierId)
        .toList(growable: false);
  }

  int _tierPriorityScore(String tierId) {
    int? bestScore;
    for (final memberId in _queueIdsForTier(tierId)) {
      final score = fairnessPriorityScoreFor(memberId);
      if (bestScore == null || score < bestScore) {
        bestScore = score;
      }
    }
    return bestScore ?? (1 << 30);
  }

  int _queuePosition(String memberId) {
    final position = queueIds.indexOf(memberId);
    return position == -1 ? (1 << 30) : position;
  }
}

class FairnessProfile {
  const FairnessProfile({
    required this.gameEntries,
    required this.eligibleGames,
    required this.projectedGameEntries,
    required this.projectedEligibleGames,
    required this.pendingDraftEntries,
    required this.waitCount,
    required this.priorityScore,
  });

  final int gameEntries;
  final int eligibleGames;
  final int projectedGameEntries;
  final int projectedEligibleGames;
  final int pendingDraftEntries;
  final int waitCount;
  final int priorityScore;

  bool get hasProjection {
    return pendingDraftEntries > 0;
  }

  bool get needsGame {
    return projectedEligibleGames > 0 &&
        projectedGameEntries < projectedEligibleGames;
  }

  String get gameLabel {
    if (hasProjection) {
      return '$gameEntries -> $projectedGameEntries/'
          '$projectedEligibleGames games';
    }
    return '$gameEntries/$eligibleGames games';
  }

  String get priorityLabel {
    if (needsGame) {
      return 'Needs game';
    }
    if (waitCount > 0) {
      return 'Waiting';
    }
    if (eligibleGames == 0 && gameEntries == 0) {
      return 'New';
    }
    return 'Balanced';
  }
}

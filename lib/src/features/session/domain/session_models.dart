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
    this.isActive = true,
  });

  final String id;
  final String name;
  final MemberGender gender;
  final String tierId;
  final bool isActive;

  Member copyWith({
    String? id,
    String? name,
    MemberGender? gender,
    String? tierId,
    bool? isActive,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      tierId: tierId ?? this.tierId,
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
    required this.tiers,
    required this.members,
    required this.queueIds,
    required this.restingIds,
    required this.courts,
    required this.nextMatches,
    required this.completedMatches,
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
      tiers: tiers,
      members: {for (final member in members) member.id: member},
      queueIds: [for (final member in members) member.id],
      restingIds: const [],
      courts: [CourtAssignment.empty(1), CourtAssignment.empty(2)],
      nextMatches: [CourtAssignment.nextMatch(1)],
      completedMatches: const [],
      waitCounts: const {},
    );
  }

  final String clubName;
  final String shareCode;
  final List<TierDefinition> tiers;
  final Map<String, Member> members;
  final List<String> queueIds;
  final List<String> restingIds;
  final List<CourtAssignment> courts;
  final List<CourtAssignment> nextMatches;
  final List<MatchRecord> completedMatches;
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
    List<TierDefinition>? tiers,
    Map<String, Member>? members,
    List<String>? queueIds,
    List<String>? restingIds,
    List<CourtAssignment>? courts,
    List<CourtAssignment>? nextMatches,
    List<MatchRecord>? completedMatches,
    Map<String, int>? waitCounts,
    String? lastMessage,
    bool clearMessage = false,
  }) {
    return SessionState(
      clubName: clubName ?? this.clubName,
      shareCode: shareCode ?? this.shareCode,
      tiers: List.unmodifiable(tiers ?? this.tiers),
      members: Map.unmodifiable(members ?? this.members),
      queueIds: List.unmodifiable(queueIds ?? this.queueIds),
      restingIds: List.unmodifiable(restingIds ?? this.restingIds),
      courts: List.unmodifiable(courts ?? this.courts),
      nextMatches: List.unmodifiable(nextMatches ?? this.nextMatches),
      completedMatches: List.unmodifiable(
        completedMatches ?? this.completedMatches,
      ),
      waitCounts: Map.unmodifiable(waitCounts ?? this.waitCounts),
      lastMessage: clearMessage ? null : lastMessage ?? this.lastMessage,
    );
  }
}

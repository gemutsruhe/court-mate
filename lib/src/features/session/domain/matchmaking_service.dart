import 'session_models.dart';

class MatchmakingService {
  const MatchmakingService();

  MatchmakingResult generate(SessionState state) {
    final availableCourts = state.courts
        .where((court) => court.status != CourtStatus.playing)
        .toList(growable: false);
    final targetCourts = availableCourts.isEmpty
        ? state.nextMatches
        : availableCourts;
    final candidateIds = state.queueIds
        .where((id) => state.members[id]?.isActive ?? false)
        .toList(growable: false);
    final proposals = <CourtAssignment>[];
    final usedIds = <String>{};
    var pool = candidateIds;

    for (final court in targetCourts) {
      if (pool.length < 4) {
        break;
      }

      final choice = _bestChoice(pool, state);
      if (choice == null) {
        break;
      }

      usedIds.addAll(choice.playerIds);
      proposals.add(
        CourtAssignment(
          id: court.id,
          number: court.number,
          teamA: choice.teamA,
          teamB: choice.teamB,
          status: CourtStatus.draft,
          creationMode: MatchCreationMode.automatic,
          note: choice.relaxedTierBalance
              ? 'Auto suggestion: tier balance relaxed'
              : 'Auto suggestion: balanced tiers',
        ),
      );
      pool = pool.where((id) => !usedIds.contains(id)).toList(growable: false);
    }

    final message = switch ((proposals.length, candidateIds.length)) {
      (0, < 4) => 'Need at least 4 queued players.',
      (0, _) => 'No available court for a new suggestion.',
      (1, _) => 'Created 1 suggested match.',
      (_, _) => 'Created ${proposals.length} suggested matches.',
    };

    return MatchmakingResult(
      proposals: proposals,
      usedPlayerIds: usedIds,
      message: message,
    );
  }

  _Choice? _bestChoice(List<String> pool, SessionState state) {
    final sortedPool = [...pool]
      ..sort((a, b) {
        final scoreA = _memberSelectionScore(a, state);
        final scoreB = _memberSelectionScore(b, state);
        return scoreA.compareTo(scoreB);
      });
    final limitedPool = sortedPool.take(16).toList(growable: false);
    final groups = _combinations(limitedPool, 4);
    _Choice? best;

    for (final group in groups) {
      final members = group.map((id) => state.members[id]).whereType<Member>();
      if (members.length != 4) {
        continue;
      }

      for (final split in _splits(group)) {
        final teamA = split.$1;
        final teamB = split.$2;
        final score = _scoreChoice(teamA, teamB, state);
        final relaxedTierBalance = !_hasSameTierDistribution(
          teamA,
          teamB,
          state,
        );
        final choice = _Choice(
          teamA: teamA,
          teamB: teamB,
          score: score,
          relaxedTierBalance: relaxedTierBalance,
        );

        if (best == null || choice.score < best.score) {
          best = choice;
        }
      }
    }

    return best;
  }

  int _scoreChoice(List<String> teamA, List<String> teamB, SessionState state) {
    final playerIds = [...teamA, ...teamB];
    final selectionScore = playerIds.fold<int>(
      0,
      (total, id) => total + _memberSelectionScore(id, state),
    );
    final tierScore = _tierBalanceScore(teamA, teamB, state);
    final formatScore = _pairFormatScore(teamA, teamB, state);
    final repeatScore = _repeatScore(teamA, teamB, state);

    return selectionScore + tierScore + formatScore + repeatScore;
  }

  int _memberSelectionScore(String memberId, SessionState state) {
    final games = state.completedMatches
        .where((match) => match.playerIds.contains(memberId))
        .length;
    final waits = state.waitCounts[memberId] ?? 0;
    final recentPenalty = _recentMatchPenalty(memberId, state);

    return (games * 18) - (waits * 24) + recentPenalty;
  }

  int _recentMatchPenalty(String memberId, SessionState state) {
    final matches = state.completedMatches;
    for (var index = matches.length - 1; index >= 0; index -= 1) {
      if (matches[index].playerIds.contains(memberId)) {
        final distance = matches.length - index;
        return switch (distance) {
          1 => 70,
          2 => 35,
          3 => 15,
          _ => 0,
        };
      }
    }
    return 0;
  }

  int _tierBalanceScore(
    List<String> teamA,
    List<String> teamB,
    SessionState state,
  ) {
    if (_hasSameTierDistribution(teamA, teamB, state)) {
      return 0;
    }

    final teamARank = _tierRankTotal(teamA, state);
    final teamBRank = _tierRankTotal(teamB, state);
    final distributionGap = _tierDistributionGap(teamA, teamB, state);

    return 45 + ((teamARank - teamBRank).abs() * 12) + (distributionGap * 20);
  }

  bool _hasSameTierDistribution(
    List<String> teamA,
    List<String> teamB,
    SessionState state,
  ) {
    return _tierDistributionGap(teamA, teamB, state) == 0;
  }

  int _tierRankTotal(List<String> playerIds, SessionState state) {
    return playerIds.fold<int>(0, (total, id) {
      final member = state.members[id];
      if (member == null) {
        return total;
      }
      return total + state.tierFor(member.tierId).rank;
    });
  }

  Map<String, int> _tierCounts(List<String> playerIds, SessionState state) {
    final counts = <String, int>{};
    for (final id in playerIds) {
      final tierId = state.members[id]?.tierId;
      if (tierId == null) {
        continue;
      }
      counts[tierId] = (counts[tierId] ?? 0) + 1;
    }
    return counts;
  }

  int _tierDistributionGap(
    List<String> teamA,
    List<String> teamB,
    SessionState state,
  ) {
    final tiers = {
      ...teamA.map((id) => state.members[id]?.tierId).whereType<String>(),
      ...teamB.map((id) => state.members[id]?.tierId).whereType<String>(),
    };
    var gap = 0;
    final countsA = _tierCounts(teamA, state);
    final countsB = _tierCounts(teamB, state);
    for (final tierId in tiers) {
      gap += ((countsA[tierId] ?? 0) - (countsB[tierId] ?? 0)).abs();
    }
    return gap;
  }

  int _pairFormatScore(
    List<String> teamA,
    List<String> teamB,
    SessionState state,
  ) {
    final formatA = _pairFormat(teamA, state);
    final formatB = _pairFormat(teamB, state);

    if (formatA == formatB) {
      return 0;
    }
    if (formatA == _PairFormat.mixed || formatB == _PairFormat.mixed) {
      return 18;
    }
    return 30;
  }

  _PairFormat _pairFormat(List<String> playerIds, SessionState state) {
    final genders = playerIds
        .map((id) => state.members[id]?.gender)
        .whereType<MemberGender>()
        .toList(growable: false);

    if (genders.length < 2 || genders.toSet().length > 1) {
      return _PairFormat.mixed;
    }
    return genders.first == MemberGender.male
        ? _PairFormat.mens
        : _PairFormat.womens;
  }

  int _repeatScore(List<String> teamA, List<String> teamB, SessionState state) {
    final partnerRepeats =
        _partnerRepeats(teamA, state) + _partnerRepeats(teamB, state);
    final opponentRepeats = _opponentRepeats(teamA, teamB, state);
    return (partnerRepeats * 26) + (opponentRepeats * 8);
  }

  int _partnerRepeats(List<String> pair, SessionState state) {
    if (pair.length != 2) {
      return 0;
    }
    return state.completedMatches.where((match) {
      return _samePair(match.teamA, pair) || _samePair(match.teamB, pair);
    }).length;
  }

  int _opponentRepeats(
    List<String> teamA,
    List<String> teamB,
    SessionState state,
  ) {
    var repeats = 0;
    for (final match in state.completedMatches) {
      for (final playerA in teamA) {
        for (final playerB in teamB) {
          if (_wereOpponents(playerA, playerB, match)) {
            repeats += 1;
          }
        }
      }
    }
    return repeats;
  }

  bool _wereOpponents(String playerA, String playerB, MatchRecord match) {
    return (match.teamA.contains(playerA) && match.teamB.contains(playerB)) ||
        (match.teamB.contains(playerA) && match.teamA.contains(playerB));
  }

  bool _samePair(List<String> first, List<String> second) {
    return first.length == second.length && first.toSet().containsAll(second);
  }

  List<List<String>> _combinations(List<String> values, int size) {
    final result = <List<String>>[];

    void collect(int start, List<String> current) {
      if (current.length == size) {
        result.add(List.unmodifiable(current));
        return;
      }

      for (var index = start; index < values.length; index += 1) {
        current.add(values[index]);
        collect(index + 1, current);
        current.removeLast();
      }
    }

    collect(0, []);
    return result;
  }

  List<(List<String>, List<String>)> _splits(List<String> group) {
    return [
      ([group[0], group[1]], [group[2], group[3]]),
      ([group[0], group[2]], [group[1], group[3]]),
      ([group[0], group[3]], [group[1], group[2]]),
    ];
  }
}

class MatchmakingResult {
  const MatchmakingResult({
    required this.proposals,
    required this.usedPlayerIds,
    required this.message,
  });

  final List<CourtAssignment> proposals;
  final Set<String> usedPlayerIds;
  final String message;
}

class _Choice {
  const _Choice({
    required this.teamA,
    required this.teamB,
    required this.score,
    required this.relaxedTierBalance,
  });

  final List<String> teamA;
  final List<String> teamB;
  final int score;
  final bool relaxedTierBalance;

  List<String> get playerIds {
    return [...teamA, ...teamB];
  }
}

enum _PairFormat { mens, womens, mixed }

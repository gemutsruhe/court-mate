import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/session_models.dart';
import 'session_controller.dart';

class OperationsDashboard extends ConsumerWidget {
  const OperationsDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    final controller = ref.read(sessionControllerProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Court Mate'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                'Code ${state.shareCode}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 920;
            final sidePanel = SizedBox(
              width: isWide ? 340 : double.infinity,
              child: _SidePanel(state: state, controller: controller),
            );
            final operationsPanel = _OperationsPanel(
              state: state,
              controller: controller,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(state: state, controller: controller),
                  const SizedBox(height: 16),
                  if (state.lastMessage != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        state.lastMessage!,
                        style: TextStyle(
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (state.lastMessage != null) const SizedBox(height: 16),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sidePanel,
                        const SizedBox(width: 20),
                        Expanded(child: operationsPanel),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sidePanel,
                        const SizedBox(height: 20),
                        operationsPanel,
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.clubName, style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${state.queueIds.length} queued, '
                '${state.restingIds.length} resting, '
                '${state.activeCourtCount} playing',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        _IconActionButton(
          icon: Icons.auto_awesome,
          label: 'Auto fill',
          onPressed: controller.autoSuggest,
        ),
        _IconActionButton(
          icon: Icons.layers_clear,
          label: 'Clear drafts',
          onPressed: controller.clearDrafts,
        ),
        _CourtStepper(state: state, controller: controller),
        _IconActionButton(
          icon: Icons.person_add_alt_1,
          label: 'Add member',
          onPressed: () => _showAddMemberDialog(context, state, controller),
        ),
      ],
    );
  }
}

class _CourtStepper extends StatelessWidget {
  const _CourtStepper({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 1, label: Text('1 court')),
        ButtonSegment(value: 2, label: Text('2')),
        ButtonSegment(value: 3, label: Text('3')),
        ButtonSegment(value: 4, label: Text('4')),
      ],
      selected: {state.courts.length.clamp(1, 4).toInt()},
      onSelectionChanged: (values) => controller.setCourtCount(values.first),
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _QueueSection(state: state, controller: controller),
        const SizedBox(height: 16),
        _DropSection(
          title: 'Rest',
          subtitle: 'Drag here when someone wants to skip a match.',
          emptyText: 'No resting players',
          memberIds: state.restingIds,
          state: state,
          onAccept: controller.moveToRest,
        ),
        const SizedBox(height: 16),
        _AnalyticsSummary(state: state),
        const SizedBox(height: 16),
        _TierManager(state: state, controller: controller),
        const SizedBox(height: 16),
        _MemberDirectory(state: state),
      ],
    );
  }
}

class _QueueSection extends StatelessWidget {
  const _QueueSection({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tiers = [...state.tiers]..sort((a, b) => a.rank.compareTo(b.rank));

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => controller.moveToQueue(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 168),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isHovering
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: isHovering
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Queue',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  _StatusPill(label: '${state.queueIds.length} ready'),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Next-match queue by tier',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (state.queueIds.isEmpty)
                const Text('No queued players')
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final tier in tiers)
                      _TierQueueGroup(
                        tier: tier,
                        memberIds: state.queueIds
                            .where(
                              (memberId) =>
                                  state.members[memberId]?.tierId == tier.id,
                            )
                            .toList(growable: false),
                        state: state,
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TierQueueGroup extends StatelessWidget {
  const _TierQueueGroup({
    required this.tier,
    required this.memberIds,
    required this.state,
  });

  final TierDefinition tier;
  final List<String> memberIds;
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    if (memberIds.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tier.name,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              Text(
                '${memberIds.length}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final memberId in memberIds)
                if (state.members[memberId] != null)
                  _PlayerChip(
                    member: state.members[memberId]!,
                    tierLabel: state.tierLabelFor(state.members[memberId]!),
                    locationLabel: state.locationLabelFor(memberId),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropSection extends StatelessWidget {
  const _DropSection({
    required this.title,
    required this.subtitle,
    required this.emptyText,
    required this.memberIds,
    required this.state,
    required this.onAccept,
  });

  final String title;
  final String subtitle;
  final String emptyText;
  final List<String> memberIds;
  final SessionState state;
  final ValueChanged<String> onAccept;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 132),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isHovering
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: isHovering
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              if (memberIds.isEmpty)
                Text(emptyText)
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final memberId in memberIds)
                      if (state.members[memberId] != null)
                        _PlayerChip(
                          member: state.members[memberId]!,
                          tierLabel: state.tierLabelFor(
                            state.members[memberId]!,
                          ),
                          locationLabel: state.locationLabelFor(memberId),
                        ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OperationsPanel extends StatelessWidget {
  const _OperationsPanel({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final availableCourts = state.courts
        .where((court) => court.status != CourtStatus.playing)
        .toList(growable: false);
    final hasWaitingMatch = state.nextMatches.any((match) => match.hasPlayers);
    final nextMatchCourts = hasWaitingMatch || availableCourts.isEmpty
        ? state.nextMatches
        : availableCourts;
    final activeCourts = state.courts
        .where((court) => court.status == CourtStatus.playing)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CourtSection(
          title: 'Next Match',
          emptyText: 'No court available for drafting.',
          courts: nextMatchCourts,
          state: state,
          controller: controller,
        ),
        const SizedBox(height: 24),
        _CourtSection(
          title: 'Active Courts',
          emptyText: 'No active courts.',
          courts: activeCourts,
          state: state,
          controller: controller,
        ),
      ],
    );
  }
}

class _CourtSection extends StatelessWidget {
  const _CourtSection({
    required this.title,
    required this.emptyText,
    required this.courts,
    required this.state,
    required this.controller,
  });

  final String title;
  final String emptyText;
  final List<CourtAssignment> courts;
  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            _StatusPill(label: '${courts.length} courts'),
          ],
        ),
        const SizedBox(height: 12),
        if (courts.isEmpty)
          Text(emptyText, style: Theme.of(context).textTheme.bodyMedium)
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final court in courts)
                SizedBox(
                  width: 360,
                  child: _CourtCard(
                    state: state,
                    court: court,
                    controller: controller,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _CourtCard extends StatelessWidget {
  const _CourtCard({
    required this.state,
    required this.court,
    required this.controller,
  });

  final SessionState state;
  final CourtAssignment court;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isPlaying = court.status == CourtStatus.playing;
    final hasOpenCourt = state.courts.any(
      (court) => court.status == CourtStatus.empty,
    );
    final canStart =
        !isPlaying && court.isFull && (!court.isNextMatch || hasOpenCourt);
    final canComplete = isPlaying && court.isFull;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isPlaying ? colorScheme.tertiaryContainer : colorScheme.surface,
        border: Border.all(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  court.displayLabel,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              _StatusPill(label: court.status.label),
              const SizedBox(width: 8),
              _StatusPill(label: court.creationMode.label),
            ],
          ),
          if (court.note != null) ...[
            const SizedBox(height: 8),
            Text(court.note!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 14),
          _TeamColumn(
            title: 'Team A',
            state: state,
            court: court,
            side: TeamSide.a,
            controller: controller,
          ),
          const SizedBox(height: 12),
          _TeamColumn(
            title: 'Team B',
            state: state,
            court: court,
            side: TeamSide.b,
            controller: controller,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start'),
                  onPressed: canStart
                      ? () => controller.startCourt(court.id)
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text('Done'),
                  onPressed: canComplete
                      ? () => controller.completeCourt(court.id)
                      : null,
                ),
              ),
              IconButton(
                tooltip: 'Clear court',
                icon: const Icon(Icons.clear),
                onPressed: () => controller.clearCourt(court.id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({
    required this.title,
    required this.state,
    required this.court,
    required this.side,
    required this.controller,
  });

  final String title;
  final SessionState state;
  final CourtAssignment court;
  final TeamSide side;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final team = side == TeamSide.a ? court.teamA : court.teamB;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var index = 0; index < 2; index += 1) ...[
              Expanded(
                child: _CourtSlot(
                  state: state,
                  court: court,
                  side: side,
                  slotIndex: index,
                  memberId: team[index],
                  controller: controller,
                ),
              ),
              if (index == 0) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

class _CourtSlot extends StatelessWidget {
  const _CourtSlot({
    required this.state,
    required this.court,
    required this.side,
    required this.slotIndex,
    required this.memberId,
    required this.controller,
  });

  final SessionState state;
  final CourtAssignment court;
  final TeamSide side;
  final int slotIndex;
  final String? memberId;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final member = memberId == null ? null : state.members[memberId];

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        controller.assignToCourt(
          memberId: details.data,
          courtId: court.id,
          side: side,
          slotIndex: slotIndex,
        );
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return Container(
          height: 88,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isHovering
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: isHovering
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: member == null
              ? Center(
                  child: Text(
                    'Drop player',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                )
              : _PlayerChip(
                  member: member,
                  tierLabel: state.tierLabelFor(member),
                  locationLabel: state.locationLabelFor(member.id),
                ),
        );
      },
    );
  }
}

class _PlayerChip extends StatelessWidget {
  const _PlayerChip({
    required this.member,
    required this.tierLabel,
    required this.locationLabel,
  });

  final Member member;
  final String tierLabel;
  final String locationLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final chip = Container(
      constraints: const BoxConstraints(minWidth: 112),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: member.gender == MemberGender.male
            ? colorScheme.primaryContainer
            : colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            member.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${member.gender.shortLabel} | $tierLabel | $locationLabel',
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );

    return Draggable<String>(
      data: member.id,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(width: 160, child: chip),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: chip),
      child: chip,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

class _AnalyticsSummary extends StatelessWidget {
  const _AnalyticsSummary({required this.state});

  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final stats = _AnalyticsStats.fromState(state);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fairness', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          _MetricRow(label: 'Completed matches', value: '${stats.matches}'),
          _MetricRow(label: 'Most games', value: stats.mostGamesLabel),
          _MetricRow(label: 'Most waits', value: stats.mostWaitsLabel),
          _MetricRow(label: 'Repeated pairs', value: '${stats.repeatedPairs}'),
          _MetricRow(
            label: 'Relaxed tier balance',
            value: '${stats.relaxedTierMatches}',
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _MemberDirectory extends StatelessWidget {
  const _MemberDirectory({required this.state});

  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final members = state.members.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Members', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          for (final member in members)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(member.name, overflow: TextOverflow.ellipsis),
                  ),
                  Text(
                    '${member.gender.shortLabel} | '
                    '${state.tierLabelFor(member)} | '
                    '${state.locationLabelFor(member.id)}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TierManager extends StatelessWidget {
  const _TierManager({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final tiers = [...state.tiers]..sort((a, b) => a.rank.compareTo(b.rank));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tiers',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Add tier',
                icon: const Icon(Icons.add),
                onPressed: controller.addTier,
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var index = 0; index < tiers.length; index += 1)
            _TierRow(
              tier: tiers[index],
              isFirst: index == 0,
              isLast: index == tiers.length - 1,
              onRename: () =>
                  _showRenameTierDialog(context, tiers[index], controller),
              onMoveUp: () => controller.moveTier(tiers[index].id, -1),
              onMoveDown: () => controller.moveTier(tiers[index].id, 1),
              onDelete: () => controller.removeTier(tiers[index].id),
            ),
        ],
      ),
    );
  }
}

class _TierRow extends StatelessWidget {
  const _TierRow({
    required this.tier,
    required this.isFirst,
    required this.isLast,
    required this.onRename,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
  });

  final TierDefinition tier;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onRename;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${tier.rank}. ${tier.name}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Rename tier',
            icon: const Icon(Icons.edit_outlined),
            onPressed: onRename,
          ),
          IconButton(
            tooltip: 'Move tier up',
            icon: const Icon(Icons.arrow_upward),
            onPressed: isFirst ? null : onMoveUp,
          ),
          IconButton(
            tooltip: 'Move tier down',
            icon: const Icon(Icons.arrow_downward),
            onPressed: isLast ? null : onMoveDown,
          ),
          IconButton(
            tooltip: 'Delete unused tier',
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _IconActionButton extends StatelessWidget {
  const _IconActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      icon: Icon(icon),
      label: Text(label),
      onPressed: onPressed,
    );
  }
}

class _AddMemberDialog extends StatefulWidget {
  const _AddMemberDialog({required this.state, required this.controller});

  final SessionState state;
  final SessionController controller;

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final TextEditingController _nameController = TextEditingController();
  MemberGender _gender = MemberGender.male;
  late String _tierId = widget.state.tiers.first.id;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add member'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(context),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<MemberGender>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: [
                for (final gender in MemberGender.values)
                  DropdownMenuItem(value: gender, child: Text(gender.label)),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() => _gender = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _tierId,
              decoration: const InputDecoration(labelText: 'Tier'),
              items: [
                for (final tier in widget.state.tiers)
                  DropdownMenuItem(value: tier.id, child: Text(tier.name)),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() => _tierId = value);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => _submit(context),
          child: const Text('Add'),
        ),
      ],
    );
  }

  void _submit(BuildContext context) {
    widget.controller.addMember(
      name: _nameController.text,
      gender: _gender,
      tierId: _tierId,
    );
    Navigator.of(context).pop();
  }
}

class _AnalyticsStats {
  const _AnalyticsStats({
    required this.matches,
    required this.mostGamesLabel,
    required this.mostWaitsLabel,
    required this.repeatedPairs,
    required this.relaxedTierMatches,
  });

  factory _AnalyticsStats.fromState(SessionState state) {
    final gamesByMember = <String, int>{};
    final pairCounts = <String, int>{};

    for (final match in state.completedMatches) {
      for (final playerId in match.playerIds) {
        gamesByMember[playerId] = (gamesByMember[playerId] ?? 0) + 1;
      }
      _incrementPair(pairCounts, match.teamA);
      _incrementPair(pairCounts, match.teamB);
    }

    final mostGames = _maxEntry(gamesByMember);
    final mostWaits = _maxEntry(state.waitCounts);

    return _AnalyticsStats(
      matches: state.completedMatches.length,
      mostGamesLabel: _entryLabel(mostGames, state),
      mostWaitsLabel: _entryLabel(mostWaits, state),
      repeatedPairs: pairCounts.values.where((count) => count > 1).length,
      relaxedTierMatches: state.completedMatches
          .where((match) => match.hadRelaxedTierBalance)
          .length,
    );
  }

  final int matches;
  final String mostGamesLabel;
  final String mostWaitsLabel;
  final int repeatedPairs;
  final int relaxedTierMatches;

  static void _incrementPair(Map<String, int> pairCounts, List<String> pair) {
    final key = [...pair]..sort();
    pairCounts[key.join(':')] = (pairCounts[key.join(':')] ?? 0) + 1;
  }

  static MapEntry<String, int>? _maxEntry(Map<String, int> values) {
    MapEntry<String, int>? best;
    for (final entry in values.entries) {
      if (best == null || entry.value > best.value) {
        best = entry;
      }
    }
    return best;
  }

  static String _entryLabel(MapEntry<String, int>? entry, SessionState state) {
    if (entry == null || entry.value == 0) {
      return '-';
    }
    return '${state.members[entry.key]?.name ?? 'Member'} (${entry.value})';
  }
}

void _showAddMemberDialog(
  BuildContext context,
  SessionState state,
  SessionController controller,
) {
  showDialog<void>(
    context: context,
    builder: (context) {
      return _AddMemberDialog(state: state, controller: controller);
    },
  );
}

void _showRenameTierDialog(
  BuildContext context,
  TierDefinition tier,
  SessionController controller,
) {
  final textController = TextEditingController(text: tier.name);
  showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Rename tier'),
        content: TextField(
          controller: textController,
          decoration: const InputDecoration(labelText: 'Tier name'),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            controller.renameTier(tier.id, textController.text);
            Navigator.of(context).pop();
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              controller.renameTier(tier.id, textController.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      );
    },
  ).whenComplete(textController.dispose);
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/driftline_controller.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../domain/thought.dart';
import '../../domain/vent.dart';
import '../../inference/clustering.dart';
import 'gravity_view.dart';
import 'headspace_view.dart';
import 'lens_controller.dart';
import 'temperature_view.dart';
import 'trajectory_view.dart';

class LensPanel extends StatefulWidget {
  const LensPanel({super.key, required this.app, required this.onInspect});

  final DriftlineController app;
  final void Function(String thoughtId) onInspect;

  @override
  State<LensPanel> createState() => _LensPanelState();
}

class _LensPanelState extends State<LensPanel> {
  final LensController _controller = LensController();
  final Set<String> _autoOpenedUnpackIds = {};
  Timer? _unpackTimer;
  bool _unpackSheetOpen = false;

  @override
  void initState() {
    super.initState();
    widget.app.addListener(_onAppChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncUnpackSchedule());
  }

  @override
  void didUpdateWidget(covariant LensPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app != widget.app) {
      oldWidget.app.removeListener(_onAppChanged);
      widget.app.addListener(_onAppChanged);
      _syncUnpackSchedule();
    }
  }

  @override
  void dispose() {
    widget.app.removeListener(_onAppChanged);
    _unpackTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onAppChanged() => _syncUnpackSchedule();

  void _syncUnpackSchedule() {
    _unpackTimer?.cancel();
    _unpackTimer = null;
    if (!mounted) return;
    final now = widget.app.clock.now();
    final parked = widget.app.parkedThoughts;
    if (parked.isEmpty) return;
    var hasDue = false;
    DateTime? earliestFuture;
    for (final thought in parked) {
      final until = thought.parkedUntil;
      if (until == null) continue;
      if (!until.isAfter(now)) {
        hasDue = true;
      } else if (earliestFuture == null || until.isBefore(earliestFuture)) {
        earliestFuture = until;
      }
    }
    if (hasDue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeAutoOpenUnpack();
      });
    }
    if (earliestFuture != null) {
      final delay = earliestFuture.difference(now);
      _unpackTimer = Timer(delay.isNegative ? Duration.zero : delay, () {
        if (!mounted) return;
        _maybeAutoOpenUnpack();
        _syncUnpackSchedule();
      });
    }
  }

  void _maybeAutoOpenUnpack() {
    if (!mounted || _unpackSheetOpen) return;
    final due = widget.app.dueParkedThoughts;
    if (due.isEmpty) return;
    if (due.every((thought) => _autoOpenedUnpackIds.contains(thought.id))) {
      return;
    }
    _autoOpenedUnpackIds.addAll(due.map((thought) => thought.id));
    _openUnpackSheet(thoughts: due);
  }

  Future<void> _openUnpackSheet({List<Thought>? thoughts}) async {
    if (_unpackSheetOpen || !mounted) return;
    final queue = thoughts ?? widget.app.parkedThoughts;
    if (queue.isEmpty) return;
    _unpackSheetOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: DriftColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (context) =>
            _UnpackSheet(app: widget.app, initialThoughts: queue),
      );
    } finally {
      _unpackSheetOpen = false;
      if (mounted) _syncUnpackSchedule();
    }
  }

  IconData _iconFor(LensKind lens) {
    switch (lens) {
      case LensKind.gravity:
        return Icons.grain;
      case LensKind.trajectory:
        return Icons.timeline;
      case LensKind.temperature:
        return Icons.thermostat_outlined;
      case LensKind.headspace:
        return Icons.bubble_chart_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, app]),
      builder: (context, _) {
        final selected = _controller.selected;
        final focusedCluster = _controller.focusedClusterId;
        final parked = app.parkedThoughts;
        final unreviewed =
            app.allThoughts
                .where(
                  (thought) =>
                      !thought.isDeleted &&
                      !thought.isParkedOrFaded &&
                      thought.reviewStatus == ReviewStatus.unreviewed &&
                      thought.ventMode != VentMode.vent,
                )
                .toList()
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeading(
              title: 'Lens',
              subtitle:
                  'Your last 30 days, held lightly. '
                  'Patterns are offered, never diagnosed.',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (unreviewed.isNotEmpty) ...[
                    InkWell(
                      key: const ValueKey('lens-review-pill'),
                      onTap: () => widget.onInspect(unreviewed.first.id),
                      borderRadius: BorderRadius.circular(999),
                      child: QuietPill(
                        label: 'Review (${unreviewed.length})',
                        icon: Icons.rate_review_outlined,
                        color: DriftColors.accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  QuietPill(
                    label: '${app.allThoughts.length} thoughts',
                    icon: Icons.fiber_manual_record,
                    color: DriftColors.accent,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Quiet mode: nothing here is a score, streak, or verdict.',
              style: theme.textTheme.labelSmall,
            ),
            if (parked.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InkWell(
                    key: const ValueKey('lens-unpack-pill'),
                    onTap: () => _openUnpackSheet(thoughts: parked),
                    borderRadius: BorderRadius.circular(999),
                    child: QuietPill(
                      label: 'Unpack (${parked.length})',
                      icon: Icons.inbox_outlined,
                      color: DriftColors.accent,
                    ),
                  ),
                ],
              ),
            ],
            if (app.nudgesOptIn && app.loopCard != null) ...[
              const SizedBox(height: 14),
              _LoopMoveCard(
                key: const ValueKey('lens-loop-card'),
                app: app,
                candidate: app.loopCard!,
              ),
            ],
            if (app.nudgesOptIn && app.lookbackCard != null) ...[
              const SizedBox(height: 14),
              _LookbackCard(
                key: const ValueKey('lens-lookback-card'),
                app: app,
                candidate: app.lookbackCard!,
              ),
            ],
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final lens in LensKind.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ValueKey('lens-tab-${lens.name}'),
                        avatar: Icon(
                          _iconFor(lens),
                          size: 15,
                          color: selected == lens
                              ? DriftColors.accent
                              : DriftColors.textSecondary,
                        ),
                        label: Text(lens.label),
                        selected: selected == lens,
                        onSelected: (_) => _controller.selectLens(lens),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_iconFor(selected), size: 18, color: DriftColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(selected.label, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 1),
                      Text(selected.subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (app.allThoughts.isEmpty)
              PanelCard(
                color: DriftColors.surfaceRaised.withValues(alpha: 0.4),
                padding: const EdgeInsets.all(18),
                child: Text(
                  'The lens is quiet for now. Capture a thought and a few '
                  'threads will begin to appear here.',
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              switch (selected) {
                LensKind.gravity =>
                  app.gravity == null
                      ? const SizedBox.shrink()
                      : GravityView(
                          lens: app.gravity!,
                          thoughts: app.allThoughts,
                          focusedClusterId: focusedCluster,
                          onFocusCluster: _controller.focusCluster,
                          onInspect: widget.onInspect,
                          onRenameCluster: app.renameCluster,
                          onResetClusterLabel: app.clearClusterLabel,
                        ),
                LensKind.trajectory =>
                  app.trajectory == null
                      ? const SizedBox.shrink()
                      : TrajectoryView(
                          lens: app.trajectory!,
                          thoughts: app.allThoughts,
                          onInspect: widget.onInspect,
                        ),
                LensKind.temperature =>
                  app.temperature == null
                      ? const SizedBox.shrink()
                      : TemperatureView(
                          lens: app.temperature!,
                          thoughts: app.allThoughts,
                          onInspect: widget.onInspect,
                        ),
                LensKind.headspace =>
                  app.headspace == null
                      ? const SizedBox.shrink()
                      : HeadspaceView(
                          lens: app.headspace!,
                          focusedClusterId: focusedCluster,
                          onFocusCluster: _controller.focusCluster,
                          onInspect: widget.onInspect,
                        ),
              },
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.touch_app_outlined,
                    size: 14,
                    color: DriftColors.textMuted,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Tap any thought to open the quiet inspector. Suggested '
                    'edges stay faint and dotted until you accept or dismiss '
                    'them there.',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
            if (app.nudgeMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                key: const ValueKey('nudge-note'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: DriftColors.accent.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: DriftColors.accent.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.spa_outlined,
                      size: 15,
                      color: DriftColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        app.nudgeMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: DriftColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _LoopMoveCard extends StatefulWidget {
  const _LoopMoveCard({super.key, required this.app, required this.candidate});

  final DriftlineController app;
  final LoopCandidate candidate;

  @override
  State<_LoopMoveCard> createState() => _LoopMoveCardState();
}

class _LoopMoveCardState extends State<_LoopMoveCard> {
  final TextEditingController _nextStepController = TextEditingController();
  bool _yesOpen = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nextStepController.dispose();
    super.dispose();
  }

  Future<void> _setDown() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.setLoopDownForNow(widget.candidate.clusterId);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not set that down just now.';
      });
    }
  }

  Future<void> _submitNextStep() async {
    if (_busy) return;
    final raw = _nextStepController.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = 'Write one small move first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.submitLoopNextStep(
        clusterId: widget.candidate.clusterId,
        nextStep: raw,
      );
    } on ArgumentError catch (argument) {
      if (!mounted) return;
      final message = argument.message;
      setState(() {
        _busy = false;
        _error = message is String ? message : 'That move could not be saved.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save that move just now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('loop-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DriftColors.accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DriftColors.accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.loop_outlined,
                  size: 16,
                  color: DriftColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.candidate.prompt,
                  key: const ValueKey('loop-card-copy'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DriftColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!_yesOpen)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  key: const ValueKey('loop-card-yes'),
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _yesOpen = true;
                          _error = null;
                        }),
                  child: const Text('Yes'),
                ),
                TextButton(
                  key: const ValueKey('loop-card-set-down'),
                  onPressed: _busy ? null : _setDown,
                  child: const Text('Set it down for now'),
                ),
              ],
            )
          else ...[
            TextField(
              key: const ValueKey('loop-next-step-input'),
              controller: _nextStepController,
              enabled: !_busy,
              maxLines: 1,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitNextStep(),
              decoration: const InputDecoration(
                hintText: 'Next step in the next 24 hours…',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton(
                  key: const ValueKey('loop-card-back'),
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _yesOpen = false;
                          _error = null;
                        }),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const ValueKey('loop-next-step-submit'),
                  onPressed: _busy ? null : _submitNextStep,
                  child: Text(_busy ? 'Saving…' : 'Save next step'),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              key: const ValueKey('loop-card-error'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: DriftColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LookbackCard extends StatefulWidget {
  const _LookbackCard({super.key, required this.app, required this.candidate});

  final DriftlineController app;
  final LookbackCandidate candidate;

  @override
  State<_LookbackCard> createState() => _LookbackCardState();
}

class _LookbackCardState extends State<_LookbackCard> {
  bool _busy = false;
  String? _error;

  Future<void> _record(LookbackOutcome outcome) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.recordLookbackOutcome(
        targetId: widget.candidate.targetId,
        outcome: outcome,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save that reflection just now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('lookback-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DriftColors.accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DriftColors.accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.history_toggle_off_outlined,
                  size: 16,
                  color: DriftColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.candidate.prompt,
                  key: const ValueKey('lookback-card-copy'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DriftColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                key: const ValueKey('lookback-faded'),
                label: const Text('Faded'),
                onPressed: _busy ? null : () => _record(LookbackOutcome.faded),
              ),
              ActionChip(
                key: const ValueKey('lookback-still-active'),
                label: const Text('Still active'),
                onPressed: _busy
                    ? null
                    : () => _record(LookbackOutcome.stillActive),
              ),
              ActionChip(
                key: const ValueKey('lookback-resolved'),
                label: const Text('Resolved'),
                onPressed: _busy
                    ? null
                    : () => _record(LookbackOutcome.resolved),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              key: const ValueKey('lookback-card-error'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: DriftColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnpackSheet extends StatefulWidget {
  const _UnpackSheet({required this.app, required this.initialThoughts});

  final DriftlineController app;
  final List<Thought> initialThoughts;

  @override
  State<_UnpackSheet> createState() => _UnpackSheetState();
}

class _UnpackSheetState extends State<_UnpackSheet> {
  late final List<Thought> _queue = [...widget.initialThoughts];
  bool _busy = false;
  String? _error;

  Future<void> _resolve(Thought thought, {required bool stillMatters}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (stillMatters) {
        await widget.app.promoteParkedThought(thought.id);
      } else {
        await widget.app.markThoughtFaded(thought.id);
      }
      if (!mounted) return;
      if (_queue.length <= 1) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _queue.removeWhere((item) => item.id == thought.id);
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not unpack that thought just now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thought = _queue.isEmpty ? null : _queue.first;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: DriftColors.outline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Unpack (${_queue.length})',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  key: const ValueKey('unpack-close'),
                  tooltip: 'Close unpack',
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Parked thoughts, held lightly. Keep what still matters; let '
              'the rest fade.',
              style: theme.textTheme.bodySmall,
            ),
            if (thought != null) ...[
              const SizedBox(height: 16),
              Container(
                key: ValueKey('unpack-card-${thought.id}'),
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: DriftColors.surfaceRaised.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: DriftColors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      thought.preview,
                      key: const ValueKey('unpack-card-preview'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      thought.isVent
                          ? 'Released pulse'
                          : 'Emotion: ${thought.emotion.label}',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('unpack-faded'),
                  onPressed: _busy
                      ? null
                      : () => _resolve(thought, stillMatters: false),
                  icon: const Icon(Icons.waves_outlined, size: 17),
                  label: const Text('Lost its charge'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('unpack-promote'),
                  onPressed: _busy
                      ? null
                      : () => _resolve(thought, stillMatters: true),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                  label: const Text('Still matters'),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const ValueKey('unpack-error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: DriftColors.danger,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/driftline_controller.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/formatting.dart';
import '../../domain/edge.dart';
import '../../domain/emotion.dart';
import '../../domain/thought.dart';
import '../../domain/vent.dart';
import '../../lenses/temperature_lens.dart';

class InspectorDrawer extends StatelessWidget {
  const InspectorDrawer({
    super.key,
    required this.app,
    required this.thoughtId,
    required this.onClose,
    required this.onOpenThought,
    required this.onDeleted,
  });

  final DriftlineController app;
  final String? thoughtId;
  final VoidCallback onClose;
  final void Function(String thoughtId) onOpenThought;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final width = math.min(420.0, MediaQuery.sizeOf(context).width * 0.93);
    final thought = app.thoughtById(thoughtId);
    return Drawer(
      width: width,
      backgroundColor: DriftColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          bottomLeft: Radius.circular(22),
        ),
        side: BorderSide(color: DriftColors.outline),
      ),
      child: SafeArea(
        child: thought == null
            ? _EmptyInspector(onClose: onClose)
            : _InspectorBody(
                app: app,
                thought: thought,
                onClose: onClose,
                onOpenThought: onOpenThought,
                onDeleted: onDeleted,
              ),
      ),
    );
  }
}

class _EmptyInspector extends StatelessWidget {
  const _EmptyInspector({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'QUIET INSPECTOR',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: DriftColors.textMuted,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close inspector',
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
          const Spacer(),
          const Icon(
            Icons.touch_app_outlined,
            size: 28,
            color: DriftColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text('Nothing selected', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Tap a thought in any lens to look closer. Accepting or dismissing '
            'suggested edges happens only here, quietly.',
            style: theme.textTheme.bodySmall,
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _InspectorBody extends StatelessWidget {
  const _InspectorBody({
    required this.app,
    required this.thought,
    required this.onClose,
    required this.onOpenThought,
    required this.onDeleted,
  });

  final DriftlineController app;
  final Thought thought;
  final VoidCallback onClose;
  final void Function(String thoughtId) onOpenThought;
  final VoidCallback onDeleted;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tombstone this thought?'),
        content: const Text(
          'It will fade from the lenses but stay as a soft tombstone so sync '
          'remembers it. Released vent words were never stored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            key: const ValueKey('confirm-tombstone'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: DriftColors.danger),
            child: const Text('Tombstone'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await app.deleteThought(thought.id);
    onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Blind until reviewed: show only raw text, a timestamp, and two
    // un-preselected pickers. No inferred emotion/state guesses and no
    // suggested edges until the user categorises the thought themselves.
    // Vent pulses keep the existing view (they have no text to review).
    if (thought.reviewStatus == ReviewStatus.unreviewed && !thought.isVent) {
      return _BlindReviewBody(app: app, thought: thought, onClose: onClose);
    }
    final isReviewed = thought.reviewStatus == ReviewStatus.reviewed;
    final effectiveState = thought.userState ?? thought.state;
    final effectiveEmotion = thought.userEmotion ?? thought.emotion;
    final stateTint = stateColor(effectiveState);
    final resolved = resolveTemperature(thought);
    final edges = app.edgesForThought(thought.id);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'QUIET INSPECTOR',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: DriftColors.textMuted,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('inspector-close'),
                tooltip: 'Close inspector',
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          QuietPill(
                            label: effectiveState.label,
                            color: stateTint,
                            icon: Icons.circle,
                          ),
                          QuietPill(
                            label: isReviewed
                                ? 'Reviewed by you'
                                : thought.stateOrigin == StateOrigin.user
                                ? 'Set by you'
                                : 'Inferred'
                                      '${thought.stateConfidence == null ? '' : ' · ${(thought.stateConfidence! * 100).round()}%'}',
                            color:
                                isReviewed ||
                                    thought.stateOrigin == StateOrigin.user
                                ? DriftColors.accent
                                : DriftColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatAge(app.clock.now(), thought.createdAt),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C151A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: DriftColors.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        thought.displayContent,
                        key: const ValueKey('inspector-content'),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: thought.isVent
                              ? DriftColors.textSecondary
                              : DriftColors.textPrimary,
                          fontStyle: thought.isVent
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                      if (thought.isVent) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Released words were never stored or synced. Only '
                          'this pulse remains.',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    QuietPill(
                      label:
                          '${effectiveEmotion.label}'
                          ' · ${(isReviewed || thought.isUserEmotion) ? 'yours' : 'inferred'}',
                      color: temperatureColor(resolved.value),
                      icon: Icons.thermostat_outlined,
                    ),
                    if (thought.pulse != null)
                      QuietPill(
                        label:
                            '${ventEmotionLabel(thought.pulse!.emotion)} '
                            'pulse · +${thought.pulse!.intensityBoost.toStringAsFixed(2)} glow',
                        color: DriftColors.warm,
                        icon: Icons.air,
                      ),
                    QuietPill(
                      label: thought.ventMode.wire == 'none'
                          ? (thought.source.wire == 'fixture'
                                ? 'Synthetic fixture'
                                : thought.source.wire == 'import'
                                ? 'Imported'
                                : 'Captured locally')
                          : 'Released vent',
                      color: DriftColors.textMuted,
                      icon: Icons.schedule,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${formatDateTime(thought.createdAt)} · '
                  '${thought.ventMode == VentMode.none ? thought.source.wire : 'vent:${thought.ventMode.wire}'}',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 20),
                Text('State', style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  isReviewed
                      ? 'You reviewed this. Your choice is the final truth.'
                      : thought.stateOrigin == StateOrigin.user
                      ? 'You set this. Inference will never overwrite your '
                            'choice.'
                      : 'Inferred from the words. Override it if it does not '
                            'fit — your choice is kept.',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final state in ThoughtState.values)
                      ChoiceChip(
                        key: ValueKey('inspector-state-${state.name}'),
                        label: Text(state.label),
                        selected: effectiveState == state,
                        onSelected: (_) {
                          if (isReviewed) {
                            app.saveBlindReview(thought.id, state: state);
                          } else {
                            app.overrideState(thought.id, state);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(effectiveState.blurb, style: theme.textTheme.labelSmall),
                if (isReviewed && effectiveState == ThoughtState.tension) ...[
                  const SizedBox(height: 12),
                  _GroundThisPrompt(app: app, thought: thought),
                ],
                const SizedBox(height: 20),
                Text('Emotion', style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  isReviewed
                      ? 'You reviewed this. Your choice is the final truth.'
                      : thought.isUserEmotion
                      ? 'You set this. Inference will never overwrite your '
                            'choice.'
                      : 'Inferred locally. Override it if it does not fit — '
                            'your choice is kept.',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final emotion in RawEmotion.values)
                      ChoiceChip(
                        key: ValueKey('inspector-emotion-${emotion.wire}'),
                        label: Text(emotion.label),
                        selected: effectiveEmotion == emotion,
                        onSelected: (_) {
                          if (isReviewed) {
                            app.saveBlindReview(thought.id, emotion: emotion);
                          } else {
                            app.overrideEmotion(thought.id, emotion);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text('Edges', style: theme.textTheme.titleSmall),
                    ),
                    Text(
                      edges.isEmpty ? 'none yet' : '${edges.length} linked',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Inference only suggests. Accepted or dismissed choices stay '
                  'put, and dismissed edges never appear in lenses.',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                if (edges.isEmpty)
                  Text(
                    'No edges touch this thought yet. They appear when a theme '
                    'echoes or settles.',
                    style: theme.textTheme.bodySmall,
                  )
                else
                  for (final edge in edges) ...[
                    _EdgeCard(
                      app: app,
                      edge: edge,
                      thought: thought,
                      onOpenThought: onOpenThought,
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const ValueKey('inspector-delete'),
                  onPressed: () => _confirmDelete(context),
                  icon: const Icon(Icons.outlined_flag, size: 16),
                  label: const Text('Tombstone thought'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: DriftColors.textSecondary,
                    side: BorderSide(
                      color: DriftColors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'No hard deletes. A tombstone stays for sync and fades from '
                  'lenses.',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GroundThisPrompt extends StatefulWidget {
  const _GroundThisPrompt({required this.app, required this.thought});

  final DriftlineController app;
  final Thought thought;

  @override
  State<_GroundThisPrompt> createState() => _GroundThisPromptState();
}

class _GroundThisPromptState extends State<_GroundThisPrompt> {
  final TextEditingController _replyController = TextEditingController();
  bool _open = false;
  bool _busy = false;
  String? _error;
  int _questionIndex = 0;

  @override
  void initState() {
    super.initState();
    _replyController.addListener(_onReplyChanged);
  }

  void _onReplyChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _replyController.removeListener(_onReplyChanged);
    _replyController.dispose();
    super.dispose();
  }

  void _openPrompt() {
    setState(() {
      _open = true;
      _error = null;
    });
  }

  void _closePrompt() {
    if (_busy) return;
    setState(() {
      _open = false;
      _error = null;
    });
  }

  void _rotateQuestion() {
    if (_busy) return;
    setState(() {
      _questionIndex = (_questionIndex + 1) % groundingQuestions.length;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final reply = _replyController.text.trim();
    if (reply.isEmpty) {
      setState(() => _error = 'Write one concrete detail first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.groundThis(thoughtId: widget.thought.id, reply: reply);
      if (!mounted) return;
      _replyController.clear();
      setState(() {
        _open = false;
        _busy = false;
        _error = null;
        _questionIndex = (_questionIndex + 1) % groundingQuestions.length;
      });
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save that anchor just now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!_open) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const ValueKey('ground-this-button'),
          onPressed: _busy ? null : _openPrompt,
          style: TextButton.styleFrom(
            foregroundColor: DriftColors.accent,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: const Size(0, 30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: theme.textTheme.labelMedium,
          ),
          icon: const Icon(Icons.anchor_outlined, size: 15),
          label: const Text('Ground this'),
        ),
      );
    }

    final canSubmit = !_busy && _replyController.text.trim().isNotEmpty;
    return Container(
      key: const ValueKey('ground-this-prompt'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DriftColors.accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DriftColors.accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.anchor_outlined,
                  size: 15,
                  color: DriftColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  groundingQuestions[_questionIndex],
                  key: const ValueKey('ground-this-question'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DriftColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('ground-this-another'),
                tooltip: 'Another question',
                onPressed: _busy ? null : _rotateQuestion,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                icon: const Icon(
                  Icons.refresh,
                  size: 15,
                  color: DriftColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('ground-this-reply'),
            controller: _replyController,
            enabled: !_busy,
            minLines: 2,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'One concrete detail…',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                key: const ValueKey('ground-this-cancel'),
                onPressed: _busy ? null : _closePrompt,
                child: const Text('Cancel'),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey('ground-this-submit'),
                onPressed: canSubmit ? _submit : null,
                child: Text(_busy ? 'Saving…' : 'Save anchor'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              key: const ValueKey('ground-this-error'),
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

/// Blind-until-reviewed view: raw text, a timestamp, and two
/// un-preselected pickers only. Inferred emotion/state and suggested
/// edges stay hidden until the user saves their own categorisation.
class _BlindReviewBody extends StatefulWidget {
  const _BlindReviewBody({
    required this.app,
    required this.thought,
    required this.onClose,
  });

  final DriftlineController app;
  final Thought thought;
  final VoidCallback onClose;

  @override
  State<_BlindReviewBody> createState() => _BlindReviewBodyState();
}

class _BlindReviewBodyState extends State<_BlindReviewBody> {
  RawEmotion? _selectedEmotion;
  RawEmotion? _suggestedEmotion;
  ThoughtState? _selectedState;

  @override
  void initState() {
    super.initState();
    _syncDraft();
  }

  @override
  void didUpdateWidget(covariant _BlindReviewBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.thought.id != widget.thought.id) {
      _syncDraft();
    }
  }

  void _syncDraft() {
    _selectedEmotion = null;
    _suggestedEmotion = null;
    _selectedState = null;
    final thought = widget.thought;
    if (thought.isUserEmotion) {
      // Carry an explicit capture mood straight into review.
      _selectedEmotion = thought.userEmotion ?? thought.emotion;
    } else {
      // Mood: Auto — offer the inferred guess as a subtle draft suggestion.
      _suggestedEmotion = thought.inferredEmotion ?? thought.emotion;
    }
  }

  bool get _canSave => _selectedEmotion != null && _selectedState != null;

  Future<void> _save() async {
    if (!_canSave) return;
    await widget.app.saveBlindReview(
      widget.thought.id,
      emotion: _selectedEmotion,
      state: _selectedState,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thought = widget.thought;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'QUIET INSPECTOR',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: DriftColors.textMuted,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('inspector-close'),
                tooltip: 'Close inspector',
                onPressed: widget.onClose,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C151A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: DriftColors.outline),
                  ),
                  child: SelectableText(
                    thought.displayContent,
                    key: const ValueKey('inspector-content'),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: DriftColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  formatDateTime(thought.createdAt),
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 20),
                Text('Raw Emotion', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final emotion in RawEmotion.values)
                      ChoiceChip(
                        key: ValueKey(
                          'inspector-blind-emotion-${emotion.wire}',
                        ),
                        label:
                            _selectedEmotion == null &&
                                _suggestedEmotion == emotion
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(emotion.label),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Suggested',
                                    key: const ValueKey(
                                      'inspector-blind-suggested-cue',
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: DriftColors.textMuted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              )
                            : Text(emotion.label),
                        selected: _selectedEmotion == emotion,
                        onSelected: (_) {
                          setState(() {
                            _selectedEmotion = emotion;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Thought State', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final state in ThoughtState.values)
                      ChoiceChip(
                        key: ValueKey('inspector-blind-state-${state.name}'),
                        label: Text(state.label),
                        selected: _selectedState == state,
                        onSelected: (selected) {
                          setState(() {
                            _selectedState = selected ? state : null;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  key: const ValueKey('inspector-save-blind-review'),
                  onPressed: _canSave ? _save : null,
                  child: const Text('Save review'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EdgeCard extends StatelessWidget {
  const _EdgeCard({
    required this.app,
    required this.edge,
    required this.thought,
    required this.onOpenThought,
  });

  final DriftlineController app;
  final Edge edge;
  final Thought thought;
  final void Function(String thoughtId) onOpenThought;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = edgeColor(edge.kind);
    final outgoing = edge.fromThoughtId == thought.id;
    final otherId = outgoing ? edge.toThoughtId : edge.fromThoughtId;
    final other = app.thoughtById(otherId);
    return Container(
      key: ValueKey('edge-card-${edge.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DriftColors.surfaceRaised.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: edge.isSuggested
              ? DriftColors.outline.withValues(alpha: 0.8)
              : color.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  edge.kind.label,
                  style: theme.textTheme.titleSmall?.copyWith(color: color),
                ),
              ),
              QuietPill(
                label: edge.status.label,
                color: edge.isAccepted
                    ? DriftColors.accent
                    : edge.isRejected
                    ? DriftColors.textMuted
                    : DriftColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '${outgoing ? 'From here' : 'Toward here'}: '
            '${other == null ? '(thought not in current lens)' : other.preview}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: DriftColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${edge.reason} · confidence ${(edge.confidence * 100).round()}%',
            key: ValueKey('edge-reason-${edge.id}'),
            softWrap: true,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(height: 1.35),
          ),
          if (other != null && edge.isSuggested)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => onOpenThought(otherId),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: theme.textTheme.labelSmall,
                ),
                child: const Text('Open other thought'),
              ),
            ),
          if (edge.isSuggested) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton(
                  key: ValueKey('accept-edge-${edge.id}'),
                  onPressed: () => app.acceptEdge(edge.id),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: const Text('Accept'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: ValueKey('dismiss-edge-${edge.id}'),
                  onPressed: () => app.rejectEdge(edge.id),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          ] else if (edge.decidedAt != null) ...[
            const SizedBox(height: 5),
            Text(
              '${edge.isAccepted ? 'Accepted' : 'Dismissed'} '
              '${formatDateTime(edge.decidedAt!)}',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ],
      ),
    );
  }
}

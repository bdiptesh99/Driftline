import 'package:material_ui/material_ui.dart';

import '../../app/driftline_controller.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/ids.dart';
import '../../domain/emotion.dart';
import 'capture_controller.dart';

const String _captureInfoCopy =
    'Stored only on this device — nothing is sent anywhere. '
    'Vent keeps only a textless pulse; the words are never stored or synced.';

const List<({String title, String body})> _captureInfoSections = [
  (
    title: 'Local-only',
    body:
        'Thoughts are stored only on this device. Inference runs on-device '
        'too; nothing is sent anywhere.',
  ),
  (
    title: 'Vent',
    body:
        'Release discards the literal text and keeps only a textless emotion '
        'pulse. Vent text is never stored or synced.',
  ),
  (
    title: 'Park',
    body:
        'Park hides a thought from lenses until the Daily Unpack Window, '
        'when you can keep it or let it fade.',
  ),
  (
    title: 'Blind-Until-Reviewed',
    body:
        'The app holds the fog; you do the clearing. Algorithmic guesses and '
        'suggested edges stay hidden until you review the thought.',
  ),
];

class CapturePanel extends StatefulWidget {
  const CapturePanel({super.key, required this.app, this.onInspect});

  final DriftlineController app;
  final void Function(String thoughtId)? onInspect;

  @override
  State<CapturePanel> createState() => _CapturePanelState();
}

class _CapturePanelState extends State<CapturePanel> {
  late final CaptureController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CaptureController(app: widget.app);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openInfoSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DriftColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          key: const ValueKey('capture-info-sheet'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SingleChildScrollView(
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
                          'How capture works',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('capture-info-close'),
                        tooltip: 'Close info',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (final section in _captureInfoSections) ...[
                    const SizedBox(height: 12),
                    Text(section.title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 3),
                    Text(section.body, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final bounded =
                constraints.hasBoundedHeight && constraints.maxHeight >= 420;
            return _buildSurface(context, expandCanvas: bounded);
          },
        );
      },
    );
  }

  Widget _buildSurface(BuildContext context, {required bool expandCanvas}) {
    final theme = Theme.of(context);
    final controller = _controller;
    final canSubmit = controller.hasText && !controller.submitting;
    final ventOn = controller.ventEnabled;
    final parkOn = controller.parkEnabled;
    final actionLabel = parkOn
        ? 'Park'
        : ventOn
        ? 'Release'
        : 'Drop';

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        key: const ValueKey('capture-surface'),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ventOn
              ? Color.alphaBlend(
                  DriftColors.warm.withValues(alpha: 0.07),
                  DriftColors.surface,
                )
              : DriftColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: ventOn
                ? DriftColors.warm.withValues(alpha: 0.55)
                : DriftColors.outline.withValues(alpha: 0.7),
          ),
          boxShadow: ventOn
              ? [
                  BoxShadow(
                    color: DriftColors.warm.withValues(alpha: 0.10),
                    blurRadius: 26,
                    spreadRadius: 1,
                  ),
                ]
              : const [],
        ),
        child: _buildCanvasColumn(
          context,
          theme,
          controller,
          canSubmit: canSubmit,
          ventOn: ventOn,
          actionLabel: actionLabel,
          expandCanvas: expandCanvas,
        ),
      ),
    );
  }

  Widget _buildCanvasColumn(
    BuildContext context,
    ThemeData theme,
    CaptureController controller, {
    required bool canSubmit,
    required bool ventOn,
    required String actionLabel,
    required bool expandCanvas,
  }) {
    final writingField = AnimatedOpacity(
      opacity: controller.justReleased ? 0.22 : 1.0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      child: TextField(
        key: const ValueKey('capture-input'),
        controller: controller.textController,
        enabled: !controller.submitting,
        expands: expandCanvas,
        minLines: expandCanvas ? null : 8,
        maxLines: expandCanvas ? null : null,
        maxLength: maxThoughtLength,
        textAlignVertical: expandCanvas
            ? TextAlignVertical.top
            : TextAlignVertical.center,
        buildCounter:
            (
              context, {
              required int currentLength,
              required bool isFocused,
              required int? maxLength,
            }) {
              if (currentLength < maxThoughtLength - 400) return null;
              return Text(
                '$currentLength / $maxThoughtLength',
                style: theme.textTheme.labelSmall,
              );
            },
        style: theme.textTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: "What's on your mind?",
          filled: true,
          fillColor: ventOn
              ? DriftColors.warm.withValues(alpha: 0.04)
              : const Color(0xFF0C151A),
          contentPadding: const EdgeInsets.all(16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: ventOn
                  ? DriftColors.warm.withValues(alpha: 0.4)
                  : DriftColors.outline,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: ventOn
                  ? DriftColors.warm.withValues(alpha: 0.4)
                  : DriftColors.outline,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: ventOn ? DriftColors.warm : DriftColors.accent,
              width: 1.3,
            ),
          ),
        ),
      ),
    );

    final children = <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: SectionHeading(
              title: 'Capture',
              subtitle: 'One unforced thought at a time.',
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            key: const ValueKey('capture-info'),
            tooltip: _captureInfoCopy,
            onPressed: _openInfoSheet,
            icon: const Icon(Icons.info_outline, size: 18),
            color: DriftColors.textMuted,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (expandCanvas) Expanded(child: writingField) else writingField,
      if (controller.moodTrayOpen) ...[
        const SizedBox(height: 10),
        _MoodTray(controller: controller),
      ],
      const SizedBox(height: 12),
      if (ventOn) ...[
        Text(
          'Release keeps only a pulse — the words are never stored or synced.',
          key: const ValueKey('capture-vent-note'),
          style: theme.textTheme.labelSmall?.copyWith(color: DriftColors.warm),
        ),
        const SizedBox(height: 8),
      ],
      if (controller.parkEnabled) ...[
        Text(
          'Hidden from lenses until the next unpack window at '
          '${controller.app.unpackWindowLabel} local time.',
          key: const ValueKey('capture-park-note'),
          style: theme.textTheme.labelSmall?.copyWith(
            color: DriftColors.accent,
          ),
        ),
        const SizedBox(height: 8),
      ],
      _CaptureToolbar(
        controller: controller,
        canSubmit: canSubmit,
        actionLabel: actionLabel,
      ),
      if (controller.confirmation != null) ...[
        const SizedBox(height: 12),
        Container(
          key: const ValueKey('capture-confirmation'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: DriftColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: DriftColors.accent.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 16,
                color: DriftColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  controller.confirmation!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DriftColors.accent,
                  ),
                ),
              ),
              if (controller.confirmation == 'Kept in your vault.' &&
                  controller.lastCapturedId != null &&
                  widget.onInspect != null)
                TextButton(
                  key: const ValueKey('capture-review-now'),
                  onPressed: () =>
                      widget.onInspect!(controller.lastCapturedId!),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: theme.textTheme.labelSmall,
                  ),
                  child: const Text('Review now'),
                ),
            ],
          ),
        ),
      ],
      if (controller.error != null) ...[
        const SizedBox(height: 10),
        Text(
          controller.error!,
          key: const ValueKey('capture-error'),
          style: theme.textTheme.bodySmall?.copyWith(color: DriftColors.danger),
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

class _MoodTray extends StatelessWidget {
  const _MoodTray({required this.controller});

  final CaptureController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('mood-tray'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: DriftColors.surfaceRaised.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DriftColors.outline.withValues(alpha: 0.8)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          ChoiceChip(
            key: const ValueKey('mood-auto'),
            label: const Text('Auto'),
            selected: controller.mood == null,
            onSelected: controller.submitting
                ? null
                : (_) => controller.selectMood(null),
            visualDensity: VisualDensity.compact,
          ),
          for (final emotion in RawEmotion.values)
            ChoiceChip(
              key: ValueKey('mood-${emotion.wire}'),
              label: Text(emotion.label),
              selected: controller.mood == emotion,
              onSelected: controller.submitting
                  ? null
                  : (_) => controller.selectMood(
                      controller.mood == emotion ? null : emotion,
                    ),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}

class _CaptureToolbar extends StatelessWidget {
  const _CaptureToolbar({
    required this.controller,
    required this.canSubmit,
    required this.actionLabel,
  });

  final CaptureController controller;
  final bool canSubmit;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ventOn = controller.ventEnabled;
    final parkOn = controller.parkEnabled;
    return Wrap(
      spacing: 6,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ActionChip(
          key: const ValueKey('capture-mood'),
          avatar: Icon(
            controller.mood == null
                ? Icons.auto_awesome_outlined
                : Icons.mood_outlined,
            size: 15,
            color: controller.mood == null
                ? DriftColors.textSecondary
                : DriftColors.accent,
          ),
          label: Text(controller.moodLabel),
          onPressed: controller.submitting ? null : controller.toggleMoodTray,
          visualDensity: VisualDensity.compact,
        ),
        FilterChip(
          key: const ValueKey('capture-vent'),
          avatar: Icon(
            Icons.air,
            size: 15,
            color: ventOn ? DriftColors.warm : DriftColors.textSecondary,
          ),
          label: const Text('Vent'),
          selected: ventOn,
          showCheckmark: false,
          onSelected: controller.submitting ? null : controller.setVentEnabled,
          selectedColor: DriftColors.warm.withValues(alpha: 0.18),
          side: BorderSide(
            color: ventOn
                ? DriftColors.warm.withValues(alpha: 0.6)
                : DriftColors.outline,
          ),
          visualDensity: VisualDensity.compact,
        ),
        Tooltip(
          message: 'Park until ${controller.app.unpackWindowLabel} local',
          child: FilterChip(
            key: const ValueKey('capture-park'),
            avatar: Icon(
              Icons.snooze_outlined,
              size: 15,
              color: parkOn ? DriftColors.accent : DriftColors.textSecondary,
            ),
            label: const Text('Park'),
            selected: parkOn,
            showCheckmark: false,
            onSelected: controller.submitting
                ? null
                : controller.setParkEnabled,
            selectedColor: DriftColors.accent.withValues(alpha: 0.18),
            side: BorderSide(
              color: parkOn
                  ? DriftColors.accent.withValues(alpha: 0.6)
                  : DriftColors.outline,
            ),
            visualDensity: VisualDensity.compact,
          ),
        ),
        FilledButton.icon(
          key: const ValueKey('capture-submit'),
          onPressed: canSubmit ? controller.submit : null,
          icon: controller.submitting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  parkOn
                      ? Icons.snooze
                      : ventOn
                      ? Icons.air
                      : Icons.check_rounded,
                  size: 17,
                ),
          label: Text(
            actionLabel,
            style: theme.textTheme.labelLarge?.copyWith(
              color: canSubmit ? const Color(0xFF07110E) : null,
            ),
          ),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            backgroundColor: parkOn
                ? DriftColors.accent
                : ventOn
                ? DriftColors.warm
                : null,
            foregroundColor: parkOn
                ? const Color(0xFF07110E)
                : ventOn
                ? const Color(0xFF1B1505)
                : null,
          ),
        ),
      ],
    );
  }
}

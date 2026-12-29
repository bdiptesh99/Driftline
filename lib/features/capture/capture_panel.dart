import 'package:material_ui/material_ui.dart';

import '../../app/driftline_controller.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/formatting.dart';
import '../../core/ids.dart';
import '../../domain/vent.dart';
import 'capture_controller.dart';

class CapturePanel extends StatefulWidget {
  const CapturePanel({super.key, required this.app});

  final DriftlineController app;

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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final controller = _controller;
        final canSubmit = controller.hasText && !controller.submitting;
        final actionLabel = !controller.ventEnabled
            ? 'Keep thought'
            : controller.ventMode == VentMode.burn
            ? 'Burn to pulse'
            : 'Seal privately';
        return PanelCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(
                title: 'Capture',
                subtitle:
                    'One unforced thought at a time. '
                    'No folders, no tags, no required state.',
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('capture-input'),
                controller: controller.textController,
                enabled: !controller.submitting,
                minLines: 4,
                maxLines: 9,
                maxLength: maxThoughtLength,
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
                style: theme.textTheme.bodyLarge,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: "What's on your mind?",
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'Temperature',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'optional · tap again to clear',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var value = 1; value <= 5; value++)
                    ChoiceChip(
                      key: ValueKey('temperature-$value'),
                      label: Text(
                        '$value ${temperatureLabel(value.toDouble())}',
                      ),
                      selected: controller.temperature == value,
                      onSelected: controller.submitting
                          ? null
                          : (selected) => controller.selectTemperature(
                              selected ? value : null,
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                decoration: BoxDecoration(
                  color: DriftColors.surfaceRaised.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: DriftColors.outline.withValues(alpha: 0.8),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vent this one',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Off by default. Never silently deleted.',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          key: const ValueKey('vent-switch'),
                          value: controller.ventEnabled,
                          onChanged: controller.submitting
                              ? null
                              : controller.setVentEnabled,
                        ),
                      ],
                    ),
                    if (controller.ventEnabled) ...[
                      const SizedBox(height: 12),
                      SegmentedButton<VentMode>(
                        segments: const [
                          ButtonSegment(
                            value: VentMode.burn,
                            label: Text('Burn'),
                            icon: Icon(
                              Icons.local_fire_department_outlined,
                              size: 16,
                            ),
                          ),
                          ButtonSegment(
                            value: VentMode.seal,
                            label: Text('Seal'),
                            icon: Icon(Icons.lock_outline, size: 16),
                          ),
                        ],
                        selected: {controller.ventMode},
                        onSelectionChanged: (selection) =>
                            controller.setVentMode(selection.first),
                        style: ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          textStyle: WidgetStatePropertyAll(
                            theme.textTheme.labelLarge,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        controller.ventMode == VentMode.burn
                            ? 'Burn keeps only a pulse — time, emotion, and '
                                  'temperature glow. The words are never stored '
                                  'or synced.'
                            : 'Seal keeps the words only in a hidden local '
                                  'layer. They are never shown in lenses, '
                                  'exported, or synced.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Text('Emotion', style: theme.textTheme.labelSmall),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final emotion in ventEmotionOptions)
                            ChoiceChip(
                              key: ValueKey('emotion-$emotion'),
                              label: Text(ventEmotionLabel(emotion)),
                              selected: controller.emotion == emotion,
                              onSelected: controller.submitting
                                  ? null
                                  : (_) => controller.setEmotion(emotion),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (controller.confirmation != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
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
                          key: const ValueKey('capture-confirmation'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: DriftColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (controller.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.error!,
                  key: const ValueKey('capture-error'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DriftColors.danger,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('capture-submit'),
                      onPressed: canSubmit ? controller.submit : null,
                      icon: controller.submitting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              controller.ventEnabled
                                  ? controller.ventMode == VentMode.burn
                                        ? Icons.local_fire_department_outlined
                                        : Icons.lock_outline
                                  : Icons.add,
                              size: 18,
                            ),
                      label: Text(actionLabel),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Saved only on this device. Inference runs locally; nothing is '
                'sent anywhere.',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

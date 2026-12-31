import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/driftline_controller.dart';
import '../../app/theme.dart';
import '../../domain/park_schedule.dart';
import '../../sync/jsonl_codec.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, required this.app});

  final DriftlineController app;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  final TextEditingController _importController = TextEditingController();
  late final TextEditingController _unpackController;
  String? _exported;
  String? _status;
  String? _error;
  String? _unpackStatus;
  String? _unpackError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _unpackController = TextEditingController(
      text: widget.app.unpackWindowLabel,
    );
  }

  @override
  void dispose() {
    _importController.dispose();
    _unpackController.dispose();
    super.dispose();
  }

  Future<void> _saveUnpackWindow({String? raw, bool showError = true}) async {
    final parsed = tryParseUnpackWindow(raw ?? _unpackController.text);
    if (parsed == null) {
      if (showError && mounted) {
        setState(() {
          _unpackError = 'Use local 24-hour time like 18:30.';
          _unpackStatus = null;
        });
      }
      return;
    }
    if (parsed.hour != widget.app.unpackHour ||
        parsed.minute != widget.app.unpackMinute) {
      await widget.app.setDailyUnpackWindow(
        hour: parsed.hour,
        minute: parsed.minute,
      );
    }
    if (!mounted) return;
    final formatted = formatUnpackWindow(parsed.hour, parsed.minute);
    if (_unpackController.text != formatted) {
      _unpackController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    setState(() {
      _unpackError = null;
      _unpackStatus = 'Daily unpack window set to $formatted (local time).';
    });
  }

  void _onUnpackChanged(String value) {
    final parsed = tryParseUnpackWindow(value);
    if (parsed != null) {
      _saveUnpackWindow(raw: value, showError: false);
    } else if (_unpackError != null || _unpackStatus != null) {
      setState(() {
        _unpackError = null;
        _unpackStatus = null;
      });
    }
  }

  Future<void> _prepareExport() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _status = null;
    });
    try {
      final text = await widget.app.exportBundle();
      if (!mounted) return;
      setState(() {
        _exported = text;
        _status =
            'Bundle ready. Nothing is uploaded — copy it into a private '
            'note or vault.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not prepare the export. Your vault is unchanged.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyExport() async {
    final text = _exported;
    if (text == null) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() {
      _status = 'Copied to the clipboard. Paste it somewhere private.';
    });
  }

  Future<void> _mergeImport() async {
    if (_busy) return;
    final raw = _importController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _error = 'Paste an exported JSONL bundle first.';
        _status = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _status = null;
    });
    try {
      final report = await widget.app.importBundle(raw);
      if (!mounted) return;
      setState(() {
        _importController.clear();
        final details = <String>[
          'added ${report.insertedThoughts} thought'
              '${report.insertedThoughts == 1 ? '' : 's'}',
          '${report.importedPulses} pulse'
              '${report.importedPulses == 1 ? '' : 's'}',
          '${report.importedUserStates} state choice'
              '${report.importedUserStates == 1 ? '' : 's'}',
          '${report.insertedEdges} new edge'
              '${report.insertedEdges == 1 ? '' : 's'}',
          '${report.updatedEdges} updated edge'
              '${report.updatedEdges == 1 ? '' : 's'}',
        ].join(', ');
        final extras = <String>[
          if (report.skippedDuplicateThoughts > 0)
            '${report.skippedDuplicateThoughts} duplicate'
                '${report.skippedDuplicateThoughts == 1 ? '' : 's'} skipped',
          if (report.conflicts > 0)
            '${report.conflicts} conflict'
                '${report.conflicts == 1 ? '' : 's'} kept local',
          if (report.warnings.isNotEmpty)
            '${report.warnings.length} note'
                '${report.warnings.length == 1 ? '' : 's'}',
        ];
        _status =
            'Merged: $details'
            '${extras.isEmpty ? '' : ' · ${extras.join(' · ')}'}.';
      });
    } on BundleFormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'That does not look like a Driftline bundle: ${error.message}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Import could not finish. Check the bundle and try again.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 580, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Settings & sync',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('settings-close'),
                    tooltip: 'Close settings',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                      decoration: BoxDecoration(
                        color: DriftColors.surfaceRaised.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: DriftColors.outline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Occasional soft nudge',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Off by default. At most one quiet line per '
                                  'session. No pop-ups, no streaks.',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            key: const ValueKey('nudges-switch'),
                            value: widget.app.nudgesOptIn,
                            onChanged: _busy
                                ? null
                                : (value) async {
                                    await widget.app.setNudgesOptIn(value);
                                    if (mounted) setState(() {});
                                  },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      key: const ValueKey('settings-unpack-card'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: DriftColors.surfaceRaised.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: DriftColors.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily unpack window',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Local time to revisit parked thoughts. No '
                            'notifications — an Unpack pill waits quietly in '
                            'Lens.',
                            style: theme.textTheme.labelSmall,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              SizedBox(
                                width: 112,
                                child: TextField(
                                  key: const ValueKey('settings-unpack-window'),
                                  controller: _unpackController,
                                  keyboardType: TextInputType.datetime,
                                  maxLength: 5,
                                  onChanged: _onUnpackChanged,
                                  onSubmitted: (_) => _saveUnpackWindow(),
                                  decoration: const InputDecoration(
                                    labelText: 'HH:MM',
                                    counterText: '',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                key: const ValueKey('settings-unpack-save'),
                                onPressed: _busy ? null : _saveUnpackWindow,
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                          if (_unpackStatus != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _unpackStatus!,
                              key: const ValueKey('settings-unpack-status'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: DriftColors.accent,
                              ),
                            ),
                          ],
                          if (_unpackError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _unpackError!,
                              key: const ValueKey('settings-unpack-error'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: DriftColors.danger,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      key: const ValueKey('settings-engine-info'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: DriftColors.surfaceRaised.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: DriftColors.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'On-device inference engine',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Engine: ${widget.app.inference.engineLabel}',
                            key: const ValueKey('settings-engine-label'),
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Model: ${widget.app.inference.modelName}',
                            key: const ValueKey('settings-model-label'),
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Embedding version: '
                            '${widget.app.inference.embeddingVersion}',
                            key: const ValueKey('settings-version-label'),
                            style: theme.textTheme.bodySmall,
                          ),
                          if (widget.app.inference.fallbackReason != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.app.inference.fallbackReason!,
                              key: const ValueKey('settings-fallback-reason'),
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Where your thoughts live',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      kIsWeb
                          ? 'On Web, browser storage is a local cache/view — '
                                'not the sole vault. Android is the vault. Export '
                                'JSONL regularly and keep it somewhere private.'
                          : 'Stored locally in this app\'s private documents '
                                'folder. No account, no cloud, no network calls. '
                                'Export JSONL regularly to keep an off-device '
                                'backup.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Export a private bundle',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Raw thoughts, emotions, vent pulses, your state '
                      'choices, and edges as JSONL. Derived inference and '
                      'released vent words are never included.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey('export-button'),
                          onPressed: _busy ? null : _prepareExport,
                          icon: const Icon(Icons.ios_share, size: 16),
                          label: const Text('Prepare export'),
                        ),
                        if (_exported != null)
                          OutlinedButton.icon(
                            key: const ValueKey('copy-export-button'),
                            onPressed: _copyExport,
                            icon: const Icon(Icons.copy_outlined, size: 16),
                            label: const Text('Copy JSONL'),
                          ),
                      ],
                    ),
                    if (_exported != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        height: 118,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0C151A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: DriftColors.outline),
                        ),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            _exported!,
                            key: const ValueKey('export-output'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: 'monospace',
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text('Import a bundle', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(
                      'Paste an exported JSONL bundle. Merges by UUID + content '
                      'hash: conflicts keep local text, decisions stay sticky, '
                      'and newest tombstones win.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const ValueKey('import-field'),
                      controller: _importController,
                      minLines: 3,
                      maxLines: 5,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Paste JSONL bundle here…',
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const ValueKey('import-button'),
                      onPressed: _busy ? null : _mergeImport,
                      icon: const Icon(Icons.merge_type, size: 17),
                      label: Text(_busy ? 'Working…' : 'Merge bundle'),
                    ),
                    if (_status != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        key: const ValueKey('settings-status'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: DriftColors.accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: DriftColors.accent.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _status!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: DriftColors.accent,
                          ),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        key: const ValueKey('settings-error'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: DriftColors.danger,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    const Divider(),
                    const SizedBox(height: 12),
                    Text(
                      'Private by default · no network calls · no accounts · '
                      'no telemetry',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

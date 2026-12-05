import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/sound_catalog.dart';
import 'package:rize/core/errors/app_exception.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/core/services/native_alarm_bridge.dart';
import 'package:rize/data/models/custom_sound_model.dart';

class SoundSelectionResult {
  final AlarmSound sound;
  final double volume;
  final bool gradualVolume;
  final bool soundEnabled;

  const SoundSelectionResult({
    required this.sound,
    required this.volume,
    required this.gradualVolume,
    required this.soundEnabled,
  });
}

class SoundLibraryScreen extends ConsumerStatefulWidget {
  final bool selectionMode;
  final String? initialSoundId;
  final String? initialCustomUri;
  final String? initialCustomName;
  final double initialVolume;
  final bool initialGradualVolume;
  final bool initialSoundEnabled;

  const SoundLibraryScreen({
    super.key,
    this.selectionMode = false,
    this.initialSoundId,
    this.initialCustomUri,
    this.initialCustomName,
    this.initialVolume = 0.85,
    this.initialGradualVolume = true,
    this.initialSoundEnabled = true,
  });

  @override
  ConsumerState<SoundLibraryScreen> createState() => _SoundLibraryScreenState();
}

class _SoundLibraryScreenState extends ConsumerState<SoundLibraryScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final NativeAlarmBridge _bridge;

  String? _playingKey;
  String? _playingLabel;
  late String _selectedId;
  String? _selectedCustomUri;
  String? _selectedCustomName;
  late double _volume;
  late bool _gradualVolume;
  late bool _soundEnabled;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bridge = ref.read(nativeAlarmBridgeProvider);
    _selectedId = widget.initialSoundId ?? SoundCatalog.defaultSoundId;
    _selectedCustomUri = widget.initialCustomUri;
    _selectedCustomName = widget.initialCustomName;
    _volume = widget.initialVolume.clamp(0.15, 1.0);
    _gradualVolume = widget.initialGradualVolume;
    _soundEnabled = widget.initialSoundEnabled;

    final startOnCustomTab =
        _selectedId == 'custom' && (_selectedCustomUri?.isNotEmpty ?? false);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: startOnCustomTab ? 1 : 0,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _stopPreview();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _bridge.stopSoundPreview();
    super.dispose();
  }

  AlarmSound get _resolvedSelectedSound => SoundCatalog.findById(
        _selectedId,
        customUri: _selectedCustomUri,
        customName: _selectedCustomName,
      );

  SoundSelectionResult get _currentResult => SoundSelectionResult(
        sound: _resolvedSelectedSound,
        volume: _soundEnabled ? _volume : 0.0,
        gradualVolume: _gradualVolume,
        soundEnabled: _soundEnabled,
      );

  Future<void> _popWithResult() async {
    await _stopPreview();
    if (!mounted) return;
    if (widget.selectionMode) {
      Navigator.of(context).pop(_currentResult);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _stopPreview() async {
    await _bridge.stopSoundPreview();
    if (mounted) {
      setState(() {
        _playingKey = null;
        _playingLabel = null;
      });
    }
  }

  Future<void> _playPreview(AlarmSound sound, {required String playKey}) async {
    if (!_soundEnabled) return;
    if (_playingKey == playKey) {
      await _stopPreview();
      return;
    }

    try {
      await _bridge.previewSound(
        soundId: sound.id,
        customUri: sound.customUri,
        volume: _volume,
      );
      if (mounted) {
        setState(() {
          _playingKey = playKey;
          _playingLabel = sound.name;
        });
      }
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: RizeColors.error),
        );
      }
    }
  }

  Future<void> _selectSound(AlarmSound sound, {required String playKey}) async {
    setState(() {
      _soundEnabled = true;
      _selectedId = sound.id;
      _selectedCustomUri = sound.isCustom ? sound.customUri : null;
      _selectedCustomName = sound.isCustom ? sound.name : null;
    });
    await _playPreview(sound, playKey: playKey);
  }

  Future<void> _pickCustomAudio() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      await _stopPreview();
      final files = await FilePicker.pickFiles(type: FileType.audio);
      final file = files.firstOrNull;
      if (file == null) return;
      final sourcePath = file.path;
      if (sourcePath == null || sourcePath.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not access selected audio file path.'),
              backgroundColor: RizeColors.error,
            ),
          );
        }
        return;
      }

      final saved = await ref.read(customSoundsProvider.notifier).importAudio(
            sourcePath: sourcePath,
            originalName: file.name,
          );

      final customAlarmSound = _toAlarmSound(saved);
      if (!mounted) return;
      setState(() {
        _soundEnabled = true;
        _selectedId = 'custom';
        _selectedCustomUri = saved.filePath;
        _selectedCustomName = saved.name;
      });
      _tabController.animateTo(1);
      await _playPreview(customAlarmSound, playKey: 'custom_${saved.id}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to import audio: $e'),
            backgroundColor: RizeColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _deleteCustomSound(CustomSoundModel sound) async {
    if (_playingKey == 'custom_${sound.id}') {
      await _stopPreview();
    }
    if (_selectedId == 'custom' && _selectedCustomUri == sound.filePath) {
      setState(() {
        _selectedId = SoundCatalog.defaultSoundId;
        _selectedCustomUri = null;
        _selectedCustomName = null;
      });
    }
    await ref.read(customSoundsProvider.notifier).deleteSound(sound);
  }

  AlarmSound _toAlarmSound(CustomSoundModel custom) {
    return AlarmSound(
      id: 'custom',
      name: custom.name,
      category: SoundCategory.digital,
      rawResourceName: SoundCatalog.defaultSoundId,
      description: 'Imported custom audio',
      isCustom: true,
      customUri: custom.filePath,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final customSoundsAsync = ref.watch(customSoundsProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _popWithResult();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popWithResult,
          ),
          title: Text(widget.selectionMode ? 'Sound' : 'Sound library'),
          actions: [
            if (_playingKey != null)
              TextButton.icon(
                onPressed: _stopPreview,
                icon: const Icon(
                  Icons.stop_circle_rounded,
                  color: RizeColors.error,
                  size: 19,
                ),
                label: const Text(
                  'Stop',
                  style: TextStyle(color: RizeColors.error),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Enable Sound',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Switch(
                      value: _soundEnabled,
                      onChanged: (v) async {
                        setState(() => _soundEnabled = v);
                        if (!v) {
                          await _stopPreview();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (_playingKey != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: RizeColors.error.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: RizeColors.error.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.graphic_eq_rounded,
                      color: RizeColors.error,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _playingLabel ?? 'Playing preview',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _stopPreview,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: RizeColors.error,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'STOP',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              dividerColor: Colors.transparent,
              indicatorColor: scheme.primary,
              indicatorWeight: 2.5,
              indicatorSize: TabBarIndicatorSize.label,
              labelColor: scheme.primary,
              unselectedLabelColor: RizeColors.textSecondary,
              labelStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'Ringtones'),
                Tab(text: 'My Music'),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _soundEnabled ? 1.0 : 0.45,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRingtonesTab(scheme),
                    _buildMyMusicTab(scheme, customSoundsAsync),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            color: RizeColors.bgSecondary,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Gradually increase volume',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Switch(
                      value: _gradualVolume,
                      onChanged: (v) => setState(() => _gradualVolume = v),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      _soundEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      color: _soundEnabled
                          ? scheme.primary
                          : RizeColors.textSecondary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: scheme.onSurface,
                          inactiveTrackColor:
                              scheme.onSurface.withValues(alpha: 0.2),
                          thumbColor: scheme.onSurface,
                        ),
                        child: Slider(
                          value: _volume,
                          min: 0.15,
                          max: 1.0,
                          onChanged: _soundEnabled
                              ? (v) => setState(() => _volume = v)
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRingtonesTab(ColorScheme scheme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: SoundCategory.values.map((category) {
        final items = SoundCatalog.builtInSounds
            .where((s) => s.category == category)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
              child: Text(
                category.label,
                style: const TextStyle(
                  color: RizeColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ...items.map((sound) {
              final isSelected = _soundEnabled && _selectedId == sound.id;
              final isPlaying = _playingKey == sound.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: () => _selectSound(sound, playKey: sound.id),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_outline_rounded,
                            color: isPlaying
                                ? scheme.primary
                                : RizeColors.textSecondary,
                            size: 24,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sound.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w500,
                                    color: isSelected
                                        ? scheme.primary
                                        : scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  sound.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: RizeColors.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 10),
                            Icon(
                              Icons.check_rounded,
                              color: scheme.primary,
                              size: 20,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildMyMusicTab(
    ColorScheme scheme,
    AsyncValue<List<CustomSoundModel>> customSoundsAsync,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: _importing ? null : _pickCustomAudio,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: scheme.outline.withValues(alpha: 0.95),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_importing)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(Icons.add_rounded, color: scheme.onSurface, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _importing ? 'Adding audio file...' : 'Add audio file',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        customSoundsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Could not load saved music: $err'),
          ),
          data: (customList) {
            if (customList.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 42),
                child: Column(
                  children: const [
                    Icon(
                      Icons.library_music_outlined,
                      size: 46,
                      color: RizeColors.textSecondary,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No custom audio added yet',
                      style: TextStyle(
                        color: RizeColors.textSecondary,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: customList.map((custom) {
                final alarmSound = _toAlarmSound(custom);
                final playKey = 'custom_${custom.id}';
                final isPlaying = _playingKey == playKey;
                final isSelected = _soundEnabled &&
                    _selectedId == 'custom' &&
                    _selectedCustomUri == custom.filePath;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => _selectSound(alarmSound, playKey: playKey),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                        child: Row(
                          children: [
                            Icon(
                              isPlaying
                                  ? Icons.stop_circle_rounded
                                  : Icons.play_circle_outline_rounded,
                              color: isPlaying
                                  ? scheme.primary
                                  : RizeColors.textSecondary,
                              size: 24,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                custom.name,
                                maxLines: 2,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                  color: isSelected
                                      ? scheme.primary
                                      : scheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isSelected)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.check_rounded,
                                  color: scheme.primary,
                                  size: 20,
                                ),
                              ),
                            IconButton(
                              tooltip: 'Remove custom audio',
                              onPressed: () => _deleteCustomSound(custom),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: RizeColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

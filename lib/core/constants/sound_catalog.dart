enum SoundCategory {
  gentle('Gentle', 'Soft chimes & harmonic pads'),
  nature('Nature', 'Organic morning soundscapes'),
  digital('Digital', 'Crisp synthesized rhythms'),
  loud('Loud', 'High-clarity brass & klaxons'),
  intense('Intense', 'Urgent tones for heavy sleepers'),
  gradual('Gradual Wake-up', 'Slowly rising melodic progressions');

  final String label;
  final String subtitle;
  const SoundCategory(this.label, this.subtitle);
}

class AlarmSound {
  final String id;
  final String name;
  final SoundCategory category;
  final String rawResourceName;
  final int durationSeconds;
  final String description;
  final bool isCustom;
  final String? customUri;

  const AlarmSound({
    required this.id,
    required this.name,
    required this.category,
    required this.rawResourceName,
    this.durationSeconds = 4,
    required this.description,
    this.isCustom = false,
    this.customUri,
  });

  AlarmSound copyWith({
    String? id,
    String? name,
    SoundCategory? category,
    String? rawResourceName,
    int? durationSeconds,
    String? description,
    bool? isCustom,
    String? customUri,
  }) {
    return AlarmSound(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      rawResourceName: rawResourceName ?? this.rawResourceName,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      description: description ?? this.description,
      isCustom: isCustom ?? this.isCustom,
      customUri: customUri ?? this.customUri,
    );
  }
}

class SoundCatalog {
  SoundCatalog._();

  static const String defaultSoundId = 'digital_thunder';

  static const List<AlarmSound> builtInSounds = [
    AlarmSound(
      id: 'gentle_dawn_chime',
      name: 'Dawn Chime',
      category: SoundCategory.gentle,
      rawResourceName: 'gentle_dawn_chime',
      durationSeconds: 4,
      description: 'Warm crystalline bell progression',
    ),
    AlarmSound(
      id: 'gentle_warm_horizon',
      name: 'Warm Horizon',
      category: SoundCategory.gentle,
      rawResourceName: 'gentle_warm_horizon',
      durationSeconds: 4,
      description: 'Smooth breathing major-seventh pad',
    ),
    AlarmSound(
      id: 'nature_morning_birds',
      name: 'Morning Chorus',
      category: SoundCategory.nature,
      rawResourceName: 'nature_morning_birds',
      durationSeconds: 4,
      description: 'Melodic dawn songbird chirps',
    ),
    AlarmSound(
      id: 'nature_brook_breeze',
      name: 'Alpine Brook',
      category: SoundCategory.nature,
      rawResourceName: 'nature_brook_breeze',
      durationSeconds: 4,
      description: 'Flowing stream with subtle wind chimes',
    ),
    AlarmSound(
      id: 'digital_thunder',
      name: 'Digital Thunder',
      category: SoundCategory.digital,
      rawResourceName: 'digital_thunder',
      durationSeconds: 3,
      description: 'Punchy sub-bass and ascending synth pulse',
    ),
    AlarmSound(
      id: 'digital_cyber_pulse',
      name: 'Cyber Pulse',
      category: SoundCategory.digital,
      rawResourceName: 'digital_cyber_pulse',
      durationSeconds: 2,
      description: 'Sharp precision telemetry arpeggio',
    ),
    AlarmSound(
      id: 'loud_brass_beacon',
      name: 'Brass Beacon',
      category: SoundCategory.loud,
      rawResourceName: 'loud_brass_beacon',
      durationSeconds: 2,
      description: 'Bold brass fifths engineered to cut through deep sleep',
    ),
    AlarmSound(
      id: 'loud_klaxon_rise',
      name: 'Klaxon Rise',
      category: SoundCategory.loud,
      rawResourceName: 'loud_klaxon_rise',
      durationSeconds: 2,
      description: 'Dual-tone classic alarm cadence',
    ),
    AlarmSound(
      id: 'intense_hyper_siren',
      name: 'Hyper Siren',
      category: SoundCategory.intense,
      rawResourceName: 'intense_hyper_siren',
      durationSeconds: 2,
      description: 'Rapid frequency sweep for ultra-heavy sleepers',
    ),
    AlarmSound(
      id: 'intense_reactor_alert',
      name: 'Reactor Alert',
      category: SoundCategory.intense,
      rawResourceName: 'intense_reactor_alert',
      durationSeconds: 2,
      description: 'Triple-burst high-contrast alarm pulse',
    ),
    AlarmSound(
      id: 'gradual_solar_ascent',
      name: 'Solar Ascent',
      category: SoundCategory.gradual,
      rawResourceName: 'gradual_solar_ascent',
      durationSeconds: 6,
      description: 'Rising octave harmonics that swell in energy',
    ),
    AlarmSound(
      id: 'gradual_stellar_wake',
      name: 'Stellar Wake',
      category: SoundCategory.gradual,
      rawResourceName: 'gradual_stellar_wake',
      durationSeconds: 6,
      description: 'Ascending six-note crystalline scale',
    ),
  ];

  static AlarmSound findById(String id, {String? customUri, String? customName}) {
    if (id == 'custom' && customUri != null && customUri.isNotEmpty) {
      return AlarmSound(
        id: 'custom',
        name: customName ?? 'Custom Audio',
        category: SoundCategory.digital,
        rawResourceName: defaultSoundId,
        description: 'Selected local audio file',
        isCustom: true,
        customUri: customUri,
      );
    }
    return builtInSounds.firstWhere(
      (s) => s.id == id,
      orElse: () => builtInSounds.firstWhere((s) => s.id == defaultSoundId),
    );
  }
}

/// Settings for sharing memorization progress with a mainstay.
class MemorizationAccountabilitySettings {
  const MemorizationAccountabilitySettings({
    this.shareWithMainstay = false,
    this.mainstayUid,
  });

  factory MemorizationAccountabilitySettings.fromJson(
    Map<String, dynamic> json,
  ) {
    return MemorizationAccountabilitySettings(
      shareWithMainstay: json['shareWithMainstay'] as bool? ?? false,
      mainstayUid: json['mainstayUid'] as String?,
    );
  }

  final bool shareWithMainstay;
  final String? mainstayUid;

  Map<String, dynamic> toJson() => {
        'shareWithMainstay': shareWithMainstay,
        if (mainstayUid != null) 'mainstayUid': mainstayUid,
      };

  MemorizationAccountabilitySettings copyWith({
    bool? shareWithMainstay,
    String? mainstayUid,
    bool clearMainstay = false,
  }) {
    return MemorizationAccountabilitySettings(
      shareWithMainstay: shareWithMainstay ?? this.shareWithMainstay,
      mainstayUid:
          clearMainstay ? null : (mainstayUid ?? this.mainstayUid),
    );
  }
}

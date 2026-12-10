/// 八字命例档案模型与 JSON 序列化（纯 Dart，零 Flutter 依赖）。
library;

import '../../domain/bazi/bazi_models.dart';

class BaziCaseRecord {
  const BaziCaseRecord({
    required this.id,
    required this.input,
    required this.pillarSummary,
    this.tags = const [],
    this.note = '',
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final BaziInput input;
  final String pillarSummary;
  final List<String> tags;
  final String note;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  BaziCaseRecord copyWith({
    BaziInput? input,
    String? pillarSummary,
    List<String>? tags,
    String? note,
    bool? isFavorite,
    DateTime? updatedAt,
  }) => BaziCaseRecord(
    id: id,
    input: input ?? this.input,
    pillarSummary: pillarSummary ?? this.pillarSummary,
    tags: tags ?? this.tags,
    note: note ?? this.note,
    isFavorite: isFavorite ?? this.isFavorite,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'pillarSummary': pillarSummary,
    'tags': tags,
    'note': note,
    'isFavorite': isFavorite,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'input': {
      'name': input.name,
      'gender': input.gender.name,
      'birthDateTime': input.birthDateTime.toIso8601String(),
      'isLunar': input.isLunar,
      'isLeapMonth': input.isLeapMonth,
      'useTrueSolarTime': input.useTrueSolarTime,
      'longitude': input.longitude,
      'cityName': input.cityName,
      'ziHourMode': input.ziHourMode.name,
    },
  };

  factory BaziCaseRecord.fromJson(Map<String, Object?> json) {
    final inp = Map<String, Object?>.from(json['input'] as Map);
    return BaziCaseRecord(
      id: json['id'] as String,
      pillarSummary: json['pillarSummary'] as String? ?? '',
      tags: (json['tags'] as List? ?? const []).cast<String>(),
      note: json['note'] as String? ?? '',
      isFavorite: json['isFavorite'] == true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      input: BaziInput(
        name: inp['name'] as String? ?? '',
        gender: BaziGender.values.byName(inp['gender'] as String? ?? 'male'),
        birthDateTime: DateTime.parse(inp['birthDateTime'] as String),
        isLunar: inp['isLunar'] == true,
        isLeapMonth: inp['isLeapMonth'] == true,
        useTrueSolarTime: inp['useTrueSolarTime'] == true,
        longitude: (inp['longitude'] as num?)?.toDouble() ?? 120.0,
        cityName: inp['cityName'] as String? ?? '北京时间（基准）',
        ziHourMode: ZiHourMode.values.byName(
          inp['ziHourMode'] as String? ?? 'splitEarlyLate',
        ),
      ),
    );
  }
}

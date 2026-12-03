import 'package:flutter/material.dart';

import '../../domain/relation_type.dart';

abstract final class RelationVisualTokens {
  static const strokeNormal = 1.0;
  static const arrowSize = 4.5;

  // 关系标签保留文字，但取消胶囊；字号进一步压缩以降低全卦总览噪声。
  static const relationLabelFontSize = 5.0;
  static const relationLabelHeight = 7.0;
  static const relationLabelHorizontalPadding = 0.0;

  static const stateLabelFontSize = 8.0;
  static const stateLabelHeight = 14.0;
  static const stateLabelRadius = 7.0;
  static const stateLabelBorderWidth = 0.70;
  static const stateLabelFillOpacity = 0.12;
  // Include the painted stroke and antialias fringe in the visual clearance.
  static const safePadding = 4.0;

  static Color colorFor(RelationType type) => switch (type) {
    RelationType.sheng ||
    RelationType.monthGenerate ||
    RelationType.dayGenerate => const Color(0xFF119E57),
    RelationType.ke ||
    RelationType.monthControl ||
    RelationType.dayControl => const Color(0xFFEC407A),
    RelationType.liuChong || RelationType.huiTouChong => const Color(0xFFF4511E),
    RelationType.liuHe || RelationType.huiTouHe => const Color(0xFF1565C0),
    RelationType.huiTouSheng => const Color(0xFF119E57),
    RelationType.huiTouKe => const Color(0xFFEC407A),
    RelationType.flyingGeneratesHidden ||
    RelationType.hiddenGeneratesFlying ||
    RelationType.flyingOvercomesHidden ||
    RelationType.hiddenOvercomesFlying => const Color(0xFF7B3FA1),
    RelationType.dongBian => const Color(0xFF2E7D32),
  };

  static bool isBackRelation(RelationType type) =>
      type == RelationType.huiTouSheng ||
      type == RelationType.huiTouKe ||
      type == RelationType.huiTouChong ||
      type == RelationType.huiTouHe;
}

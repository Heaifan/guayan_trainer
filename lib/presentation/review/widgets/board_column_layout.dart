/// 审卦卦盘表头与爻行共用的设计坐标（左生走廊 30dp · 右克走廊 30dp）。
class BoardColumnLayout {
  BoardColumnLayout._();

  static const width = 432.0;
  static const sixSpiritLeft = 8.0;
  static const sixSpiritWidth = 24.0;
  static const primaryHiddenLeft = 34.0;
  static const primaryHiddenWidth = 40.0;
  static const oppositeHiddenLeft = 76.0;
  static const oppositeHiddenWidth = 40.0;

  // 左生走廊：116..146 (30dp)
  static const leftCorridorWidth = 30.0;
  static const mainTextLeft = 146.0;
  static const mainTextWidth = 62.0;

  // 右克走廊：208..238 (30dp)
  static const rightCorridorWidth = 30.0;
  static const mainShiYingLeft =
      mainTextLeft + mainTextWidth + rightCorridorWidth; // 238.0
  static const mainYaoLeft = mainShiYingLeft + 14.0 + 4.0; // 256.0
  static const movingMarkerCenterX = mainYaoLeft + 24.0 + 12.0; // 292.0
  static const changedYaoLeft = movingMarkerCenterX + 12.0; // 304.0
  static const changedYaoShiGap = 10.0;
  static const changedShiYingLeft = changedYaoLeft + 24 + changedYaoShiGap; // 338.0
  static const changedTextLeft = changedShiYingLeft + 14.0 + yaoGap; // 360.0
  static const changedTextWidth = 62.0;
  static const centralHeaderLeft = mainShiYingLeft;
  static const centralHeaderWidth = changedShiYingLeft + 14 - mainShiYingLeft;
  static const yaoGap = 8.0;
}

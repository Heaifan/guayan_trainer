/// 八字干支与四维关系数据模型（纯 Dart，零 Flutter 依赖）。
library;

enum BaziRelationScope {
  stem('天干'),
  branch('地支');

  const BaziRelationScope(this.label);
  final String label;
}

enum BaziRelationCategory {
  he('合'),
  chong('冲'),
  xingHaiPo('刑害破'),
  ke('克');

  const BaziRelationCategory(this.label);
  final String label;
}

enum BaziRelationViewMode {
  ganZhi('干支'),
  liuTong('流通'),
  gongWei('宫位'),
  liuQin('六亲');

  const BaziRelationViewMode(this.label);
  final String label;
}

class BaziRelation {
  const BaziRelation({
    required this.id,
    required this.scope,
    required this.category,
    required this.kind,
    required this.label,
    required this.pillarIndices,
    required this.involvesLuck,
    this.isDirectional = false,
    this.isDashed = false,
  });

  final String id;
  final BaziRelationScope scope;
  final BaziRelationCategory category;
  final String kind;
  final String label;
  final List<int> pillarIndices;
  final bool involvesLuck;

  /// 是否绘制有向箭头（如相生流通、相克、六亲生克）。
  final bool isDirectional;

  /// 是否使用虚线（如地支暗合）。
  final bool isDashed;
}

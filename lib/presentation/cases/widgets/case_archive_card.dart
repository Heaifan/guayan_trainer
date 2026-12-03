import 'package:flutter/material.dart';

import '../../../domain/cases/case_record.dart';
import '../../casting/casting_tokens.dart';

/// 卦例档案卡片：标题 + 收藏/操作 + 卦象与动爻胶囊 + 时间与审卦入口。
class CaseArchiveCard extends StatelessWidget {
  const CaseArchiveCard({
    super.key,
    required this.record,
    required this.deleted,
    required this.batchMode,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onSelect,
    required this.onFavorite,
    required this.onMore,
    required this.onRestore,
    required this.onDelete,
  });

  final CaseRecord record;
  final bool deleted;
  final bool batchMode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<bool> onSelect;
  final VoidCallback onFavorite;
  final VoidCallback onMore;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final snap = record.snapshot;
    final movingCount = snap.lines
        .where((l) => l.movementType.isMoving)
        .length;
    final hasChanged =
        movingCount > 0 &&
        snap.changedHexagramName != null &&
        snap.changedHexagramName!.isNotEmpty;
    final hexLabel = hasChanged
        ? '${snap.originalHexagramName} → ${snap.changedHexagramName}'
        : snap.originalHexagramName;
    final borderColor = selected
        ? CastingTokens.accent
        : (record.isFavorite && !deleted
              ? CastingTokens.completeBorder
              : CastingTokens.border);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: deleted
            ? null
            : (batchMode ? () => onSelect(!selected) : onTap),
        onLongPress: deleted ? onDelete : onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          decoration: BoxDecoration(
            color: selected
                ? CastingTokens.surfaceActive
                : CastingTokens.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (batchMode && !deleted) ...[
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: selected,
                        onChanged: (v) => onSelect(v ?? false),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      record.subjectDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.textPrimary,
                      ),
                    ),
                  ),
                  if (!deleted) ...[
                    IconButton(
                      tooltip: record.isFavorite ? '取消收藏' : '收藏',
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 19,
                      icon: Icon(
                        record.isFavorite ? Icons.star : Icons.star_border,
                        color: record.isFavorite
                            ? CastingTokens.traditionalGold
                            : CastingTokens.borderActive,
                      ),
                      onPressed: onFavorite,
                    ),
                    IconButton(
                      tooltip: '更多操作',
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      icon: const Icon(
                        Icons.more_horiz,
                        color: CastingTokens.textSecondary,
                      ),
                      onPressed: onMore,
                    ),
                  ] else ...[
                    IconButton(
                      tooltip: '恢复',
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 19,
                      icon: const Icon(
                        Icons.restore,
                        color: CastingTokens.accent,
                      ),
                      onPressed: onRestore,
                    ),
                    IconButton(
                      tooltip: '永久删除',
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 19,
                      icon: const Icon(
                        Icons.delete_forever,
                        color: CastingTokens.relationRed,
                      ),
                      onPressed: onDelete,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: hasChanged
                          ? CastingTokens.accentSurface
                          : CastingTokens.relationBlueSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: hasChanged
                            ? CastingTokens.accentBorder
                            : CastingTokens.relationBlueBorder,
                      ),
                    ),
                    child: Text(
                      hexLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: hasChanged
                            ? CastingTokens.accent
                            : CastingTokens.pillarTeal,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: movingCount > 0
                          ? const Color(0xFFFDF8EE)
                          : CastingTokens.surfaceSoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: movingCount > 0
                            ? const Color(0xFFD9C196)
                            : CastingTokens.border,
                      ),
                    ),
                    child: Text(
                      movingCount > 0 ? '$movingCount 动爻' : '静卦',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: movingCount > 0
                            ? CastingTokens.guaNameGold
                            : CastingTokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(
                height: 1,
                thickness: 1,
                color: CastingTokens.divider,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _metaLine(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: CastingTokens.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    deleted ? '已移入回收站' : '审卦 ›',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: deleted
                          ? CastingTokens.textMuted
                          : CastingTokens.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _metaLine() {
    final t = record.snapshot.castingTime;
    final date =
        '${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} '
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final dayGanZhi = record.snapshot.calendar?.dayGanZhi;
    return dayGanZhi == null || dayGanZhi.isEmpty
        ? date
        : '$date · $dayGanZhi日';
  }
}

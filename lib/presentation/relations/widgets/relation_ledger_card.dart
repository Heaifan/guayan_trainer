import 'package:flutter/material.dart';

import '../../../domain/relation_type.dart';
import '../../../domain/relations/relation_record.dart';
import '../../casting/casting_tokens.dart';
import '../relation_endpoint_presenter.dart';
import 'relation_glyph.dart';

/// 关系台账卡片：左侧 4dp 语义色条 + 端点对比 + 分类胶囊与备注入口。
class RelationLedgerCard extends StatelessWidget {
  const RelationLedgerCard({
    super.key,
    required this.record,
    required this.presenter,
    this.note,
    required this.onTap,
  });

  final RelationRecord record;
  final RelationEndpointPresenter presenter;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _semanticColor(record);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: CastingTokens.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CastingTokens.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
                    child: record.kind == RelationKind.state
                        ? _StateContent(
                            record: record,
                            presenter: presenter,
                            accent: accent,
                            note: note,
                          )
                        : _RelationContent(
                            record: record,
                            presenter: presenter,
                            accent: accent,
                            note: note,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _semanticColor(RelationRecord record) {
    if (record.sourceKind == RelationSourceKind.user) {
      return CastingTokens.traditionalGold;
    }
    if (record.kind == RelationKind.state) {
      return CastingTokens.pillarTeal;
    }
    return switch (record.relationType) {
      RelationType.ke ||
      RelationType.huiTouKe ||
      RelationType.monthControl ||
      RelationType.dayControl ||
      RelationType.flyingOvercomesHidden ||
      RelationType.hiddenOvercomesFlying ||
      RelationType.liuChong => CastingTokens.relationRed,
      _ => CastingTokens.accent,
    };
  }
}

class _RelationContent extends StatelessWidget {
  const _RelationContent({
    required this.record,
    required this.presenter,
    required this.accent,
    this.note,
  });

  final RelationRecord record;
  final RelationEndpointPresenter presenter;
  final Color accent;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final from = presenter.present(record.fromRef!);
    final to = presenter.present(record.toRef!);
    final hasNote = note != null && note!.trim().isNotEmpty;
    final categoryLabel = presenter.categoryName(
      record.category,
      record.relationType,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _EndpointBlock(value: from, tagColor: accent)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: RelationGlyph(type: record.relationType!),
            ),
            Expanded(child: _EndpointBlock(value: to, alignEnd: true)),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, thickness: 1, color: CastingTokens.divider),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                categoryLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                hasNote
                    ? '备注：${note!.trim()}'
                    : (record.sourceKind == RelationSourceKind.user
                        ? '手动连线'
                        : presenter.sourceName()),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: CastingTokens.textSecondary,
                ),
              ),
            ),
            Text(
              hasNote ? '已备注 ›' : '详情 ›',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: hasNote ? accent : CastingTokens.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StateContent extends StatelessWidget {
  const _StateContent({
    required this.record,
    required this.presenter,
    required this.accent,
    this.note,
  });

  final RelationRecord record;
  final RelationEndpointPresenter presenter;
  final Color accent;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final endpoint = record.participants.isEmpty
        ? null
        : presenter.present(record.participants.first);
    final hasNote = note != null && note!.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (endpoint != null)
              Expanded(child: _EndpointBlock(value: endpoint, tagColor: accent)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: CastingTokens.relationBlueSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CastingTokens.relationBlueBorder),
              ),
              child: Text(
                record.title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, thickness: 1, color: CastingTokens.divider),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '状态',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                hasNote ? '备注：${note!.trim()}' : presenter.sourceName(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: CastingTokens.textSecondary,
                ),
              ),
            ),
            Text(
              hasNote ? '已备注 ›' : '详情 ›',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: hasNote ? accent : CastingTokens.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EndpointBlock extends StatelessWidget {
  const _EndpointBlock({
    required this.value,
    this.alignEnd = false,
    this.tagColor,
  });

  final RelationEndpointDisplay value;
  final bool alignEnd;
  final Color? tagColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          value.position,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: tagColor ?? CastingTokens.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value.identity,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.right : TextAlign.left,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: CastingTokens.textPrimary,
          ),
        ),
      ],
    );
  }
}

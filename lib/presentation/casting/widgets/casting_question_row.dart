import 'package:flutter/material.dart';

import '../casting_tokens.dart';
import 'casting_chip.dart';

/// 问事信息 · 第二行（内联直接输入文本，无需弹窗）。
class CastingQuestionRow extends StatefulWidget {
  const CastingQuestionRow({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<CastingQuestionRow> createState() => _CastingQuestionRowState();
}

class _CastingQuestionRowState extends State<CastingQuestionRow> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant CastingQuestionRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final complete = _controller.text.trim().isNotEmpty;
    return Container(
      key: const Key('question_row'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '问事信息',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: CastingTokens.textPrimary,
                  height: 1.2,
                ),
              ),
              const Spacer(),
              if (complete)
                const CastingChip(
                  key: Key('question_status_chip'),
                  label: '已完成',
                  background: CastingTokens.completeSurface,
                  border: CastingTokens.completeBorder,
                  width: 62,
                )
              else
                const CastingChip(
                  key: Key('question_status_chip'),
                  label: '待完善',
                  background: CastingTokens.lockedSurface,
                  border: CastingTokens.lockedBorder,
                  width: 62,
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('question_text_field'),
            controller: _controller,
            onChanged: (text) {
              setState(() {});
              widget.onChanged(text);
            },
            style: const TextStyle(
              fontSize: 13,
              color: CastingTokens.textPrimary,
              height: 1.3,
            ),
            decoration: InputDecoration(
              hintText: '直接输入要占问的事情（如：项目推进是否顺利？）',
              hintStyle: const TextStyle(
                fontSize: 12,
                color: CastingTokens.textSecondary,
              ),
              filled: true,
              fillColor: CastingTokens.surfaceSoft,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              suffixIcon: complete
                  ? IconButton(
                      key: const Key('question_clear_btn'),
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: CastingTokens.textSecondary,
                      ),
                      onPressed: () {
                        _controller.clear();
                        setState(() {});
                        widget.onChanged('');
                      },
                      tooltip: '清空问事',
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: CastingTokens.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: CastingTokens.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: CastingTokens.accentBorder,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 规则编辑器统一 XYUI 底部选择面板（白底卡片选项 + 紧凑搜索框）。
Future<String?> showRulePickerSheet(
  BuildContext context, {
  required String title,
  required List<String> items,
}) {
  var query = '';
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CastingTokens.page,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) {
        final filtered = items
            .where((item) => item.toLowerCase().contains(query.toLowerCase()))
            .toList();
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .68,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: CastingTokens.borderActive,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CastingTokens.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '共 ${filtered.length} 项',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CastingTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      style: const TextStyle(
                        fontSize: 13,
                        color: CastingTokens.textPrimary,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: CastingTokens.textSecondary,
                        ),
                        hintText: '搜索',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: CastingTokens.textMuted,
                        ),
                        filled: true,
                        fillColor: CastingTokens.surface,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: CastingTokens.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: CastingTokens.border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: CastingTokens.accentBorder,
                            width: 1.4,
                          ),
                        ),
                      ),
                      onChanged: (value) => setSheetState(() => query = value),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 18),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return Material(
                        color: CastingTokens.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: CastingTokens.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          title: Text(
                            item,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: CastingTokens.textPrimary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: CastingTokens.textMuted,
                          ),
                          onTap: () => Navigator.pop(context, item),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// 规则编辑器统一 XYUI 单行文本弹窗。
Future<String?> showRuleTextInputDialog(
  BuildContext context, {
  required String title,
  required String initialValue,
  required String hintText,
  String? helperText,
}) {
  final controller = TextEditingController(text: initialValue);
  return showDialog<String>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: CastingTokens.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: hintText,
                helperText: helperText,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, controller.text.trim()),
                  child: const Text('确定'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// 规则编辑器统一 XYUI 自定义神煞弹窗。
Future<({String id, String name, String description})?>
    showCustomShenShaDialog(BuildContext context) async {
  final idController = TextEditingController(text: 'shensha.custom.');
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: CastingTokens.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '新建自定义神煞',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: idController,
              decoration: const InputDecoration(labelText: '稳定 ID'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: '名称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(labelText: '说明'),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('取消'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('保存'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (saved != true || nameController.text.trim().isEmpty) return null;
  return (
    id: idController.text.trim(),
    name: nameController.text.trim(),
    description: descriptionController.text.trim(),
  );
}

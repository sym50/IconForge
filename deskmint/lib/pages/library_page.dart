import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';

import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/icon_badge.dart';
import '../widgets/prism_card.dart';
import '../widgets/shortcut_grid.dart';
import '../widgets/tap.dart';

class LibraryPage extends StatefulWidget {
  final AppController controller;
  const LibraryPage({super.key, required this.controller});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late final TextEditingController _searchCtrl;
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final ctrl = widget.controller;
    final items = ctrl.filteredShortcuts;
    const folders = ['全部', '桌面', '任务栏', '开始菜单', '文件夹'];

    return DropTarget(
      onDragDone: (detail) async {
        for (final f in detail.files) {
          if (await FileSystemEntity.isDirectory(f.path) && mounted) {
            ctrl.addDroppedFolder(f.path);
            return;
          }
        }
      },
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '图标库',
                            style: theme.text(
                              size: 26,
                              weight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${items.length}',
                            style: theme.text(
                              size: 14,
                              weight: FontWeight.w600,
                              color: theme.faint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Tap(
                          radius: 99,
                          normalBg: theme.raised,
                          hoverBg: theme.hover,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          onTap: () {
                            if (!ctrl.shortcutLoading) ctrl.refreshShortcuts();
                          },
                          child: Text('刷新', style: theme.text(size: 12)),
                        ),
                        const SizedBox(width: 8),
                        Tap(
                          radius: 99,
                          normalBg: theme.raised,
                          hoverBg: theme.hover,
                          borderColor: theme.line,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          onTap: ctrl.importLocalIconPack,
                          child: Text(
                            '导入图标包',
                            style: theme.text(
                              size: 12,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tap(
                          radius: 99,
                          normalBg: ctrl.batchMode
                              ? theme.accentColor
                              : theme.raised,
                          hoverBg: ctrl.batchMode
                              ? theme.accentColor
                              : theme.hover,
                          borderColor: ctrl.batchMode ? null : theme.line,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          onTap: ctrl.toggleBatchMode,
                          child: Text(
                            ctrl.batchMode
                                ? '完成 (${ctrl.batchSelectedIds.length})'
                                : '批量',
                            style: theme.text(
                              size: 12,
                              weight: FontWeight.w600,
                              color: ctrl.batchMode
                                  ? theme.accentInk
                                  : theme.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      width: 260,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: ShapeDecoration(
                        color: theme.glassSurface(0.84),
                        shape: theme.squircle(14, borderColor: theme.line),
                      ),
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          if (_searchCtrl.text.isEmpty)
                            Text(
                              '搜索应用...',
                              style: theme.text(size: 13, color: theme.faint),
                            ),
                          EditableText(
                            controller: _searchCtrl,
                            focusNode: _searchFocus,
                            style: theme.text(size: 13),
                            cursorColor: theme.accentColor,
                            backgroundCursorColor: theme.raised,
                            onChanged: ctrl.setSearch,
                          ),
                        ],
                      ),
                    ),
                    for (final f in folders)
                      Tap(
                        radius: 99,
                        normalBg: ctrl.folderFilter == f
                            ? theme.accentColor
                            : theme.glassSurface(),
                        hoverBg: ctrl.folderFilter == f
                            ? theme.accentColor
                            : theme.hover,
                        borderColor: ctrl.folderFilter == f ? null : theme.line,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        onTap: () => ctrl.setFolderFilter(f),
                        child: Text(
                          f,
                          style: theme.text(
                            size: 12,
                            weight: ctrl.folderFilter == f
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: ctrl.folderFilter == f
                                ? theme.accentInk
                                : theme.muted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (ctrl.shortcutLoading ||
                    ctrl.shortcutScanFailed ||
                    items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      ctrl.shortcutLoading
                          ? '正在扫描 Windows 快捷方式…'
                          : ctrl.shortcutScanFailed
                          ? '扫描失败，点「刷新」重试'
                          : '没有符合条件的快捷方式',
                      style: theme.text(size: 13, color: theme.muted),
                    ),
                  ),
              ],
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, ctrl.showDock ? 104 : 28),
            sliver: ShortcutGrid(
              count: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return DropTarget(
                  key: ValueKey(item.id),
                  onDragDone: (detail) async {
                    if (detail.files.isEmpty) return;
                    final path = detail.files.first.path;
                    if (await FileSystemEntity.isFile(path) && mounted) {
                      ctrl.applyDroppedIcon(item.id, path);
                    }
                  },
                  child: PrismRimCard(
                    selected:
                        ctrl.batchMode &&
                        ctrl.batchSelectedIds.contains(item.id),
                    onTap: () => ctrl.batchMode
                        ? ctrl.toggleBatchItem(item.id)
                        : ctrl.openEditor(item.id),
                    child: Row(
                      children: [
                        IconBadge(item: item, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.text(
                                  size: 13.5,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.status == ShortcutStatus.broken
                                    ? '${item.folder} · 已失效'
                                    : item.folder,
                                style: theme.text(
                                  size: 11.5,
                                  color: theme.faint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

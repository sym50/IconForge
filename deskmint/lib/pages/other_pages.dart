import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import '../models/shortcut_item.dart';
import '../theme/ypm_theme.dart';
import '../widgets/pixel_pet.dart';
import '../widgets/tap.dart';

class SettingsPage extends StatefulWidget {
  final AppController controller;
  const SettingsPage({super.key, required this.controller});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _sourceCtrl;
  final FocusNode _sourceFocus = FocusNode();
  bool _petDropHover = false;

  @override
  void initState() {
    super.initState();
    _sourceCtrl = TextEditingController(text: widget.controller.communitySourceUrl);
    LocalPetGifLoader.libraryVersion.addListener(_onPetLibraryChanged);
  }

  void _onPetLibraryChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pickAndUploadPets() async {
    final res = await FilePicker.platform.pickFiles(
      dialogTitle: '选择多状态宠物包 (.zip) 或动图 (.gif / .webp / .png)',
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['zip', 'gif', 'webp', 'png'],
    );
    if (res == null || res.files.isEmpty) return;
    final paths = res.files.map((f) => f.path).whereType<String>();
    final count = LocalPetGifLoader.importFiles(paths);
    if (count > 0) {
      widget.controller.showToast('已导入 $count 个自定义桌宠');
    } else {
      widget.controller.showToast('未在所选文件/压缩包中找到支持的动图');
    }
  }

  @override
  void dispose() {
    LocalPetGifLoader.libraryVersion.removeListener(_onPetLibraryChanged);
    _sourceCtrl.dispose();
    _sourceFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final controller = widget.controller;
    final customEntries = LocalPetGifLoader.listLocalEntries();
    final activeCustom = LocalPetGifLoader.activeCustomPetId;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Text('设置', style: theme.text(size: 26, weight: FontWeight.w800)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('色板', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in PrismPalette.values)
                    Tap(
                      radius: 12,
                      normalBg: controller.palette == p ? theme.accentSoft : theme.ground,
                      hoverBg: theme.raised,
                      borderColor: controller.palette == p ? theme.accentColor : theme.line,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      onTap: () => controller.setPalette(p),
                      child: Text(
                        p.label,
                        style: theme.text(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: controller.palette == p ? theme.accentColor : theme.muted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('强调色', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in YpmAccent.values)
                    Tap(
                      radius: 99,
                      normalBg: controller.accent == a ? theme.accentSoft : theme.ground,
                      hoverBg: theme.raised,
                      borderColor: controller.accent == a ? theme.accentColor : theme.line,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      onTap: () => controller.setAccent(a),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: theme.accentOf(a), shape: BoxShape.circle)),
                          const SizedBox(width: 7),
                          Text(a.label, style: theme.text(size: 12)),
                        ],
                      ),
                    ),
                ],
              ),
              Container(height: 1, color: theme.line, margin: const EdgeInsets.symmetric(vertical: 14)),
              Row(
                children: [
                  Expanded(child: Text('字符波纹海背景（ASCII Ripple）', style: theme.text(size: 13.5, weight: FontWeight.w600))),
                  Tap(
                    radius: 99,
                    normalBg: controller.showRippleSea ? theme.accentColor : theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    onTap: controller.toggleRippleSea,
                    child: Text(
                      controller.showRippleSea ? '已开启' : '关闭',
                      style: theme.text(size: 12, weight: FontWeight.w600, color: controller.showRippleSea ? theme.accentInk : theme.muted),
                    ),
                  ),
                ],
              ),
              Container(height: 1, color: theme.line, margin: const EdgeInsets.symmetric(vertical: 14)),
              Row(
                children: [
                  Expanded(child: Text('桌面宠物', style: theme.text(size: 13.5, weight: FontWeight.w600))),
                  Tap(
                    radius: 99,
                    normalBg: controller.showPixelPet ? theme.accentColor : theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    onTap: controller.togglePixelPet,
                    child: Text(
                      controller.showPixelPet ? '已开启' : '关闭',
                      style: theme.text(size: 12, weight: FontWeight.w600, color: controller.showPixelPet ? theme.accentInk : theme.muted),
                    ),
                  ),
                ],
              ),
              if (controller.showPixelPet) ...[
                const SizedBox(height: 12),
                DropTarget(
                  onDragEntered: (_) => setState(() => _petDropHover = true),
                  onDragExited: (_) => setState(() => _petDropHover = false),
                  onDragDone: (detail) {
                    setState(() => _petDropHover = false);
                    final count = LocalPetGifLoader.importFiles(detail.files.map((e) => e.path));
                    if (count > 0) {
                      controller.showToast('已导入 $count 个自定义桌宠');
                    } else {
                      controller.showToast('未识别到支持的宠物包或动图');
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(14),
                    decoration: ShapeDecoration(
                      color: _petDropHover ? theme.accentSoft : theme.ground,
                      shape: theme.squircle(
                        14,
                        borderColor: _petDropHover ? theme.accentColor : theme.line,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '自定义宠物包 / GIF 上传',
                                    style: theme.text(size: 12.5, weight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '支持拖入 .zip 多状态宠物包、文件夹或 .gif / .webp / .png（自动联动待机、干活、完成、休眠动作）',
                                    style: theme.text(size: 11.5, color: theme.muted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Tap(
                              radius: 99,
                              normalBg: theme.accentColor,
                              hoverBg: theme.accentColor.withValues(alpha: 0.88),
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                              onTap: _pickAndUploadPets,
                              child: Text(
                                '上传宠物包 / GIF',
                                style: theme.text(size: 12, weight: FontWeight.w700, color: theme.accentInk),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Tap(
                              radius: 99,
                              normalBg: theme.raised,
                              hoverBg: theme.hover,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              onTap: LocalPetGifLoader.openPetsFolder,
                              child: Text('打开目录', style: theme.text(size: 12, color: theme.muted)),
                            ),
                          ],
                        ),
                        if (customEntries.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in customEntries)
                                _CustomPetTile(
                                  entry: entry,
                                  selected: activeCustom == entry.id ||
                                      (activeCustom == null && entry.id == customEntries.first.id),
                                  onSelect: () => LocalPetGifLoader.selectCustomPet(entry.id),
                                  onDelete: () {
                                    LocalPetGifLoader.deleteEntry(entry);
                                    controller.showToast('已移除「${entry.name}」');
                                  },
                                ),
                              Tap(
                                radius: 12,
                                normalBg: theme.raised,
                                hoverBg: theme.hover,
                                borderColor: theme.line,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                                onTap: () {
                                  LocalPetGifLoader.clearAllCustomPets();
                                  controller.showToast('已恢复内置默认贴纸');
                                },
                                child: Text('清空自定义', style: theme.text(size: 11.5, color: theme.muted)),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in PixelPetStyle.values)
                      Tap(
                        radius: 99,
                        normalBg: (activeCustom == '' || customEntries.isEmpty) && controller.petStyle == s
                            ? theme.accentSoft
                            : theme.ground,
                        hoverBg: theme.raised,
                        borderColor: (activeCustom == '' || customEntries.isEmpty) && controller.petStyle == s
                            ? theme.accentColor
                            : theme.line,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        onTap: () {
                          LocalPetGifLoader.selectCustomPet('');
                          controller.setPetStyle(s);
                        },
                        child: Text(
                          s.label,
                          style: theme.text(
                            size: 12,
                            weight: (activeCustom == '' || customEntries.isEmpty) && controller.petStyle == s
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: (activeCustom == '' || customEntries.isEmpty) && controller.petStyle == s
                                ? theme.accentColor
                                : theme.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 在线图标源（默认预填，支持自定义修改）
        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('在线图标源', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: ShapeDecoration(
                  color: theme.ground,
                  shape: theme.squircle(12, borderColor: theme.line),
                ),
                child: EditableText(
                  controller: _sourceCtrl,
                  focusNode: _sourceFocus,
                  style: theme.text(size: 12.5),
                  cursorColor: theme.accentColor,
                  backgroundCursorColor: theme.raised,
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Tap(
                    radius: 99,
                    normalBg: theme.accentColor,
                    hoverBg: theme.accentColor.withValues(alpha: 0.88),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    onTap: () => controller.subscribeCommunitySource(_sourceCtrl.text),
                    child: Text('保存并拉取清单', style: theme.text(size: 12, weight: FontWeight.w700, color: theme.accentInk)),
                  ),
                  const SizedBox(width: 8),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    onTap: () {
                      controller.resetCommunitySource();
                      _sourceCtrl.text = controller.communitySourceUrl;
                    },
                    child: Text('恢复默认', style: theme.text(size: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(18),
          decoration: ShapeDecoration(
            color: theme.glassSurface(),
            shape: theme.squircle(20, borderColor: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('数据与维护', style: theme.text(size: 13, weight: FontWeight.w700, color: theme.muted)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: controller.triggerBackup,
                    child: Text('WebDAV 备份（上次：${controller.lastBackup}）', style: theme.text(size: 12)),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: controller.restoreAllSnapshots,
                    child: Text('一键还原全部原始图标', style: theme.text(size: 12)),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: () => controller.showToast('已重建 Windows 图标缓存'),
                    child: Text('修复系统图标缓存', style: theme.text(size: 12)),
                  ),
                  Tap(
                    radius: 99,
                    normalBg: theme.raised,
                    hoverBg: theme.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: () => controller.showToast('已打开 shell:AppsFolder，拖拽即可创建商店应用快捷方式'),
                    child: Text('创建微软商店应用快捷方式', style: theme.text(size: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CustomPetTile extends StatelessWidget {
  final LocalPetEntry entry;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  const _CustomPetTile({
    required this.entry,
    required this.selected,
    required this.onSelect,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    final preview = entry.previewFile;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Tap(
          radius: 12,
          normalBg: selected ? theme.accentSoft : theme.surface,
          hoverBg: theme.raised,
          borderColor: selected ? theme.accentColor : theme.line,
          padding: const EdgeInsets.all(6),
          onTap: onSelect,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              children: [
                if (preview != null)
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        preview,
                        width: 44,
                        height: 44,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                if (entry.isPack)
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: theme.ground.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${entry.stateCount}态',
                        style: theme.text(size: 8.5, weight: FontWeight.w700, color: theme.accentColor),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          top: -5,
          right: -5,
          child: Tap(
            radius: 99,
            normalBg: theme.surface,
            hoverBg: const Color(0xFFC42B1C),
            borderColor: theme.lineStrong,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            onTap: onDelete,
            child: Text('×', style: theme.text(size: 11, weight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

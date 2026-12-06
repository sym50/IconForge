import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import '../services/itunes_search.dart';
import '../theme/ypm_theme.dart';
import 'tap.dart';

class ITunesIconPicker extends StatefulWidget {
  final String initialQuery;
  final ValueChanged<Uint8List> onSelect;

  const ITunesIconPicker({
    super.key,
    required this.initialQuery,
    required this.onSelect,
  });

  @override
  State<ITunesIconPicker> createState() => _ITunesIconPickerState();
}

class _ITunesIconPickerState extends State<ITunesIconPicker> {
  static const _service = ITunesSearch();
  late final TextEditingController _query;
  final FocusNode _focus = FocusNode();
  List<ITunesIcon> _icons = const [];
  bool _searching = false;
  ITunesIcon? _loadingArtwork;
  String? _message;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_searching || _loadingArtwork != null) return;
    final query = _query.text.trim();
    if (query.isEmpty) {
      setState(() => _message = '请输入应用名称');
      return;
    }
    setState(() {
      _searching = true;
      _icons = const [];
      _message = null;
    });
    try {
      final icons = await _service.search(query);
      if (!mounted) return;
      setState(() {
        _icons = icons;
        _message = icons.isEmpty ? '没有找到图标，试试应用的英文名。' : null;
      });
    } catch (_) {
      if (mounted) setState(() => _message = '无法连接 iTunes，请检查网络或代理后重试。');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _select(ITunesIcon icon) async {
    if (_loadingArtwork != null) return;
    setState(() {
      _loadingArtwork = icon;
      _message = null;
    });
    try {
      final bytes = await _service.loadArtwork(icon);
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 48);
      codec.dispose();
      if (mounted) widget.onSelect(bytes);
    } catch (_) {
      if (mounted) setState(() => _message = '图标下载或解码失败，请重试。');
    } finally {
      if (mounted) setState(() => _loadingArtwork = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: ShapeDecoration(
                  color: theme.ground,
                  shape: theme.squircle(10, borderColor: theme.line),
                ),
                child: EditableText(
                  controller: _query,
                  focusNode: _focus,
                  style: theme.text(size: 13),
                  cursorColor: theme.accentColor,
                  backgroundCursorColor: theme.raised,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tap(
              radius: 12,
              normalBg: theme.accentColor,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onTap: _searching || _loadingArtwork != null ? null : _search,
              child: Text(
                _searching ? '搜索中…' : '搜索',
                style: theme.text(size: 12, color: theme.accentInk),
              ),
            ),
          ],
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _message!,
              style: theme.text(size: 12, color: theme.muted),
            ),
          ),
        if (_icons.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _icons.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final icon = _icons[index];
                return Semantics(
                  label: '${icon.name} · ${icon.artist}',
                  child: SizedBox(
                    width: 75,
                    child: Tap(
                      radius: 10,
                      normalBg: theme.raised,
                      hoverBg: theme.hover,
                      padding: const EdgeInsets.all(6),
                      onTap: _loadingArtwork == null
                          ? () => _select(icon)
                          : null,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 42,
                            width: 42,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: Image.network(
                                icon.thumbnail.toString(),
                                fit: BoxFit.contain,
                                cacheWidth:
                                    (42 *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .ceil(),
                                errorBuilder: (_, __, ___) => Center(
                                  child: Text(
                                    '♪',
                                    style: theme.text(
                                      size: 20,
                                      color: theme.faint,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _loadingArtwork == icon ? '下载中…' : icon.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.text(size: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

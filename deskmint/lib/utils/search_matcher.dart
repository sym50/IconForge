/// 支持应用名、常用中文拼音首字母与英文缩写子序列的极速匹配
class SmartSearchMatcher {
  static const _cnInitials = <String, String>{
    '微': 'w', '信': 'x', '网': 'w', '易': 'y', '云': 'y', '音': 'y', '乐': 'y',
    '剪': 'j', '映': 'y', '哔': 'b', '哩': 'l', '飞': 'f', '书': 's', '钉': 'd',
    '腾': 't', '讯': 'x', '会': 'h', '议': 'y', '百': 'b', '度': 'd', '盘': 'p',
    '迅': 'x', '雷': 'l', '搜': 's', '狗': 'g', '夸': 'k', '克': 'k', '终': 'z',
    '端': 'd', '设': 's', '置': 'z', '桌': 'z', '面': 'm', '任': 'r', '务': 'w',
  };

  static bool matches(String name, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    final lower = name.toLowerCase();
    if (lower.contains(q)) return true;

    // 1. 英文单词首字母 + 常用中文拼音首字母拼接（如 "VS Code" -> "vc", "微信" -> "wx"）
    final initials = StringBuffer();
    final parts = lower.split(RegExp(r'[\s\-_]+'));
    for (final p in parts) {
      if (p.isEmpty) continue;
      final first = p[0];
      initials.write(_cnInitials[first] ?? first);
    }
    if (initials.toString().contains(q)) return true;

    // 2. 逐字符中文首字母串
    final allInitials = StringBuffer();
    for (final rune in name.runes) {
      final ch = String.fromCharCode(rune);
      allInitials.write(_cnInitials[ch] ?? ch.toLowerCase());
    }
    if (allInitials.toString().contains(q)) return true;

    // 3. 顺序子序列模糊匹配（如 "vsc" -> "vs code", "ypm" -> "yesplaymusic"）
    int qi = 0;
    for (int i = 0; i < lower.length && qi < q.length; i++) {
      if (lower[i] == q[qi]) qi++;
    }
    return qi == q.length;
  }
}

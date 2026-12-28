/// 车迷牌簿 V9.5 的公司字典、车牌地区映射与文本判定工具
/// 全部规则逐条对齐 9.5 版 HTML。
library;

/// 公司简写 → 公司全称（9.5 版完整字典：广州 / 深圳 / 佛山 / 港澳）
const Map<String, String> companyDict = {
  // 广州巴士集团
  '巴士一分': '广州巴士集团一分公司',
  '巴士二分': '广州巴士集团二分公司',
  '巴士三分': '广州巴士集团三分公司',
  '巴士四分': '广州巴士集团四分公司',
  '巴士五分': '广州巴士集团五分公司',
  '巴士电车': '广州巴士集团电车分公司',
  '巴士自动': '广州巴士集团自动驾驶分公司',
  // 广州各公司
  '一汽': '广州市一汽巴士有限公司',
  '二汽': '广州市第二巴士有限公司',
  '二巴': '广州市第二巴士有限公司',
  '珍宝': '广州珍宝巴士有限公司',
  '白马': '广州市白马巴士有限公司',
  '新穗': '广州新穗巴士有限公司',
  '马会': '广州马会巴士有限公司',
  '番禺': '广州番禺巴士有限公司',
  '番广': '广州市番广客运有限公司',
  '锦信': '广州锦信公交有限公司',
  '创大': '广州创大公交有限公司',
  '南沙巴士': '广州巴士集团南沙巴士有限公司',
  '南沙交通': '广州南沙交通发展有限公司',
  '南沙润信': '广州南沙润信公交有限公司',
  '花都公汽': '广州市花都公共汽车有限公司',
  '花都恒通': '广州花都恒通客运发展有限公司',
  '粤运': '广州市粤运汽车运输有限公司',
  '增城分': '广州巴士集团增城分公司',
  '荔通': '广州市荔通公共汽车有限公司',
  '从化分': '广州巴士集团从化分公司',
  '从化公汽': '广州市从化公共汽车有限公司',
  '顺途': '广州顺途公共汽车有限公司',
  '空港快线': '广州白云国际机场空港快线运输有限公司',
  '巴士': '广州巴士集团有限公司',
  // 深圳
  '深巴公汽': '深圳巴士集团公共汽车分公司',
  '深巴二分': '深圳巴士集团第二分公司',
  '深巴三分': '深圳巴士集团第三分公司',
  '深巴四分': '深圳巴士集团第四分公司',
  '深巴五分': '深圳巴士集团第五分公司',
  '深汕巴士': '深汕巴士有限公司',
  '东部一分': '东部公交一分公司',
  '东部二分': '东部公交二分公司',
  '东部三分': '东部公交三分公司',
  '东部五分': '东部公交五分公司',
  '西部一分': '西部公汽一分公司',
  '西部二分': '西部公汽二分公司',
  '西部三分': '西部公汽三分公司',
  '西部四分': '西部公汽四分公司',
  '东部公交': '深圳东部公交',
  '东部': '深圳东部公交',
  '深巴': '深圳巴士集团',
  '西部公汽': '深圳西部公汽',
  '西部': '深圳西部公汽',
  // 佛山
  '佛山粤运': '佛山市粤运公共交通有限公司',
  '佛汽公交': '佛山市汽车运输集团有限公司公交分公司',
  '禅南公交': '佛山市禅南公共交通有限公司',
  '佛广': '佛山市南海佛广公共汽车有限公司',
  '官窑民众': '佛山市南海区官窑民众公交客运有限公司',
  '顺汽公交': '佛山市顺德区顺汽公交有限公司',
  '新协力': '佛山市新协力汽车运输有限公司',
  '顺德鸿运': '佛山市顺德区鸿运公共交通有限公司',
  '高明安通': '佛山市高明区安通汽车客运有限公司',
  '高明氢裕': '佛山市高明区氢裕公交客运有限公司',
  '三水恒景': '佛山市三水区恒景城市交通有限公司',
  '三水国鸿': '佛山市三水区国鸿公共交通有限公司',
  '禅运城巴': '佛山市禅运城巴有限公司',
  '佛山恒通': '佛山市恒通客运有限公司',
  '顺德汽运': '广东顺德汽车运输集团有限公司',
  '三水运发': '佛山市三水运发有限公司',
  '三水粤景': '佛山市三水粤景汽车运输有限公司',
  '南海喜程': '佛山市南海区喜程汽车客运有限公司',
  // 港澳
  '九巴': '香港九龙巴士',
  '城巴': '香港城巴',
  '新福利': '澳门新福利',
  '澳巴': '澳门澳巴',
  // 佛山补充（来源：佛山公交百科 fsbus.top）
  '禅城粤运': '佛山市粤运公共交通有限公司',
  '粤运公交': '佛山市粤运公共交通有限公司',
  '佛广公汽': '佛山市南海佛广公共汽车有限公司',
  '佛云交投': '佛山市佛云新能源交通投资发展有限公司',
  '蓝鲸运输': '佛山市蓝鲸运输有限公司',
  '新蓝鲸': '佛山市蓝鲸运输有限公司',
  '鸿运公交': '佛山市顺德区鸿运公共交通有限公司',
  '佛汽': '佛山市汽车运输集团有限公司',
};

/// 去重后的公司全称列表（供导入时的公司联想下拉使用）
final List<String> companyList = [...{...companyDict.values}];

/// 车牌字母 → 城市/地区（已核实：粤A-粤W，跳过 I/O；佛山占 E/X/Y）
const Map<String, String> plateRegion = {
  'A': '广州',
  'B': '深圳',
  'C': '珠海',
  'D': '汕头',
  'E': '佛山',
  'F': '韶关',
  'G': '湛江',
  'H': '肇庆',
  'J': '江门',
  'K': '茂名',
  'L': '惠州',
  'M': '梅州',
  'N': '汕尾',
  'P': '河源',
  'Q': '阳江',
  'R': '清远',
  'S': '东莞',
  'T': '中山',
  'U': '潮州',
  'V': '揭阳',
  'W': '云浮',
  'X': '佛山', // 佛山历史号牌（已停发新牌，存量沿用）
  'Y': '佛山',
};

final RegExp _plateRegionRe = RegExp(r'粤([A-Z])');
// 注意：用非捕获组让 $ 正确作用于"公交/交通"整体，而非仅最后一个字
final RegExp _companyRe =
    RegExp(r'(公司|分公司|巴士集团|车队|[一二三四五]分|有限|(公交|交通|客运)公司|集团)');
// 注意：不能含"场/站/线/车"或数字，否则"机场快线""定制公交"这类线路名会被误判
final RegExp _remarkRe = RegExp(r'承包|通勤|接送|停车场|总站|分站|年|月|日');
// 结构化线路：123路 / M1 / E2 / B3 / 夜5路 / 纯数字<=3位
final RegExp _structuredRouteRe = RegExp(
  r'([A-Z0-9]+路[A-Z]*|M[0-9]+|E[0-9]+|B[0-9]+|夜[0-9]+路|^[0-9]{1,3}$)',
  caseSensitive: false,
);

/// 从车牌提取地区（如 "粤A08533D" → "广州"），无法识别返回 ''
String regionFromPlate(String plate) {
  final m = _plateRegionRe.firstMatch(plate);
  if (m == null) return '';
  return plateRegion[m.group(1)!] ?? '';
}

/// 车牌规范化：去掉"场内"前缀（深圳内部车）、去中点/空格、统一大写
String normalizePlate(String p) {
  return p
      .replaceFirst(RegExp(r'^场内\s*'), '')
      .replaceAll(RegExp(r'[·\s]'), '')
      .toUpperCase();
}

/// 是否更像"公司/车队"而不是线路名
bool isCompanyText(String s) {
  if (s.isEmpty) return false;
  return _companyRe.hasMatch(s);
}

/// 是否更像"备注/站点信息"而不是线路名
bool isRemarkText(String s) {
  if (s.isEmpty) return false;
  return isCompanyText(s) || _remarkRe.hasMatch(s);
}

/// 是否像结构化线路（123路 / M1 / E2 / B3 / 夜5路 / 纯数字<=3位）
bool isStructuredRoute(String s) {
  return _structuredRouteRe.hasMatch(s);
}

/// 公司名映射：精确 → 完整公司名 → 去空格精确 → 整名包含短名（短名长度≥2，优先更具体的）
String mapCompany(String name) {
  if (name.isEmpty) return name;
  final exact = companyDict[name];
  if (exact != null) return exact;
  final trimmed = name.trim();
  // 已是完整公司名则原样返回，避免"深圳巴士集团"被短名"巴士"误映射成广州巴士集团
  if (companyList.contains(trimmed)) return trimmed;
  final stripped = name.replaceAll(RegExp(r'\s+'), '');
  if (companyList.contains(stripped)) return stripped;
  final strippedExact = companyDict[stripped];
  if (strippedExact != null) return strippedExact;
  final trimmedExact = companyDict[trimmed];
  if (trimmedExact != null) return trimmedExact;
  final keys = companyDict.keys
      .where((k) => k.length >= 2 && stripped.contains(k))
      .toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  if (keys.isNotEmpty) return companyDict[keys.first]!;
  return name;
}

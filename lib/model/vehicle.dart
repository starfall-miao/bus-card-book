/// 车辆数据模型（对齐「车迷牌簿 V9.5」）
///
/// 与 9.5 版 HTML 的 localStorage (`busData_v9`) 字段完全一致，便于数据互通。
library;

const List<String> statusList = [
  '未拍',
  '已拍原色',
  '已拍广告',
  '待重拍',
];

/// 状态对应的主题色（供 UI 使用）
enum StatusColor { gray, green, amber, red }

String _s(dynamic v, String fallback) {
  final s = v?.toString();
  return (s == null || s.isEmpty) ? fallback : s;
}

class Vehicle {
  final String id;
  final String idCode; // 自编号
  final String plate; // 车牌
  final String route; // 线路
  final String model; // 车型
  final String company; // 公司
  final String region; // 地区
  final String remark; // 备注
  final String status; // 拍摄状态
  final String adInfo; // 广告内容

  const Vehicle({
    required this.id,
    required this.idCode,
    required this.plate,
    required this.route,
    required this.model,
    required this.company,
    required this.region,
    required this.remark,
    required this.status,
    required this.adInfo,
  });

  factory Vehicle.empty() => Vehicle(
        id: genId(),
        idCode: '-',
        plate: '',
        route: '待分配',
        model: '未分类',
        company: '未知公司',
        region: '未分类',
        remark: '',
        status: statusList.first,
        adInfo: '',
      );

  /// 兼容 9.5 / 旧版 JSON 字段；空字段按 9.5 normalizeVehicle 规则补默认值
  factory Vehicle.fromJson(Map<String, dynamic> j) {
    final rawStatus = j['status'];
    return Vehicle(
      id: _s(j['id'], genId()),
      idCode: _s(j['idCode'], '-'),
      plate: _s(j['plate'], ''),
      route: _s(j['route'], '待分配'),
      model: _s(j['model'], '未分类'),
      company: _s(j['company'], '未知公司'),
      region: _s(j['region'], '未分类'),
      remark: _s(j['remark'], ''),
      status: rawStatus is String && statusList.contains(rawStatus)
          ? rawStatus
          : statusList.first,
      adInfo: _s(j['adInfo'], ''),
    );
  }

  Vehicle copyWith({
    String? id,
    String? idCode,
    String? plate,
    String? route,
    String? model,
    String? company,
    String? region,
    String? remark,
    String? status,
    String? adInfo,
  }) {
    return Vehicle(
      id: id ?? this.id,
      idCode: idCode ?? this.idCode,
      plate: plate ?? this.plate,
      route: route ?? this.route,
      model: model ?? this.model,
      company: company ?? this.company,
      region: region ?? this.region,
      remark: remark ?? this.remark,
      status: status ?? this.status,
      adInfo: adInfo ?? this.adInfo,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'idCode': idCode,
        'plate': plate,
        'route': route,
        'model': model,
        'company': company,
        'region': region,
        'remark': remark,
        'status': status,
        'adInfo': adInfo,
      };

  /// 9.5 唯一键：自编号（没有则用车牌）+ 地区，避免不同地区同自编号误合并
  String get uniqueKey {
    final idc = (idCode.isNotEmpty && idCode != '-') ? idCode : plate;
    final regionKey =
        (region.isNotEmpty && region != '未分类' && region != '未分类地区')
            ? region
            : '';
    return '$idc|$regionKey';
  }

  /// 是否已经拍摄过（非"未拍"）
  bool get isShot => status != statusList.first;

  StatusColor get statusColor {
    switch (status) {
      case '已拍原色':
        return StatusColor.green;
      case '已拍广告':
        return StatusColor.amber;
      case '待重拍':
        return StatusColor.red;
      default:
        return StatusColor.gray;
    }
  }
}

String genId() {
  final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final us = (DateTime.now().microsecond % 1000).toString().padLeft(3, '0');
  return 'v$ts$us';
}

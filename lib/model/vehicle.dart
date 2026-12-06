/// 车辆数据模型 + 拍摄状态机
/// 与原 HTML 版本的 localStorage(`busData_v6`) 字段保持一致，便于数据互通。
library;

const List<String> statusList = [
  '未拍',
  '已拍原色',
  '已拍广告',
  '待重拍',
];

/// 状态对应的主题色（供 UI 使用）
enum StatusColor { gray, green, amber, red }

class Vehicle {
  final String id;
  final String idCode; // 自编号
  final String plate; // 车牌（唯一键）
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
        model: '未分类车型',
        company: '未知公司',
        region: '未分类地区',
        remark: '',
        status: statusList.first,
        adInfo: '',
      );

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

  /// 兼容原 HTML 版本字段（id 为字符串，status 需校验合法性）
  factory Vehicle.fromJson(Map<String, dynamic> j) => Vehicle(
        id: (j['id'] ?? genId()).toString(),
        idCode: (j['idCode'] ?? '-').toString(),
        plate: (j['plate'] ?? '').toString(),
        route: (j['route'] ?? '').toString(),
        model: (j['model'] ?? '').toString(),
        company: (j['company'] ?? '').toString(),
        region: (j['region'] ?? '').toString(),
        remark: (j['remark'] ?? '').toString(),
        status: statusList.contains(j['status']) ? j['status'] as String : statusList.first,
        adInfo: (j['adInfo'] ?? '').toString(),
      );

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
  return DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
      (DateTime.now().microsecond % 1000).toString().padLeft(3, '0');
}

/// 推进到下一个状态，返回 (新状态, 是否需要输入广告内容)
(String, bool) nextStatus(String current) {
  final idx = statusList.indexOf(current);
  final next = statusList[(idx + 1) % statusList.length];
  return (next, next == '已拍广告');
}

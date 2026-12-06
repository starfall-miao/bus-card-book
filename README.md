# 🚌 车迷牌簿系统 Flutter 多端客户端

由原 **车迷牌簿系统 V7.4**（单文件 HTML + React）迁移而来的 Flutter 多端应用，功能对齐 Web 版并针对移动/桌面端增强了交互与视觉。

## ✨ 功能

- **拍摄状态流转**：未拍 → 已拍原色 → 已拍广告 → 待重拍 → 循环。点击卡片切换，「已拍广告」弹出广告内容输入，长按查看详情。
- **智能导入**：粘贴维基百科/表格数据，自动解析车牌、线路、自编号，识别广告备注；按车牌智能合并（新增/更新/状态重置），与 Web 版逻辑一致。
- **公司字典**：`一汽/番广/九巴` 等简写自动映射全称；车型括号后缀（如 `(三分)`）自动归入公司。
- **分组与筛选**：按线路/车型/公司/地区分组，支持名称/数量排序，地区筛选，车牌/线路/自编号多字段搜索。
- **数据管理**：导出 JSON 备份、导入恢复、按车型/地区/当前筛选批量删除、清空全库（危险区二次确认）。
- **本地持久化**：`shared_preferences`，沿用 Web 版 `busData_v6` 键，数据格式互通。
- **Material 3**：深色模式自适应、响应式网格布局（手机 1 列 / 平板 2 列 / 桌面 3 列）。

## 📱 支持平台

| 平台 | 产物 | 备注 |
|------|------|------|
| Android | 分 ABI APK（arm64-v8a / armeabi-v7a / x86_64）+ AAB | 真正按 CPU 架构拆分 |
| iOS | `.ipa`（arm64，未签名） | iOS 仅 arm64，无可拆 |
| macOS | `.zip`（arm64） | GitHub runner 为 Apple Silicon；x86_64 Mac 可用 Rosetta 2 运行 |
| Windows | `.zip`（x64） | Flutter 对 windows-arm64 支持尚不完整 |
| Linux | `.tar.gz`（x64） | GitHub runner 为 x64，Flutter 不支持 x64→arm64 交叉编译 |
| Web | 静态站点 `.zip` | 可部署到任意静态托管 |

## 🚀 本地构建

```bash
flutter pub get
flutter test            # 单元测试（解析器 + 合并逻辑）
dart analyze
flutter build apk --release --split-per-abi   # Android 分 ABI
flutter run -d <device>
```

## 🤖 CI/CD

`.github/workflows/build.yml` 在推送到 `main` 或打 `v*` tag 时自动构建全部平台并上传 Artifacts；打 tag 时额外创建 GitHub Release 并附上所有产物。

- Android release 签名：CI 内用 `keytool` 临时生成 keystore（可在仓库 Secrets 配置 `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_PASSWORD` 覆盖默认 `changeit`），**不提交任何密钥到仓库**。
- 本地如需 release 签名，设置环境变量 `ANDROID_KEYSTORE_FILE` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`。
- 依赖：`file_picker 13.x`（SDK36 兼容）+ `share_plus 13.x`，导出统一走系统保存对话框/分享面板。

## 🔭 后续迭代方向

- **云同步**：接入 Supabase/Firebase，多设备同步 + 冲突解决
- **拍照记录**：每台车关联实拍照片，卡片缩略图
- **统计大屏**：按地区/公司/车型的拍摄进度图表、导出 Excel
- **离线优先架构**：引入 drift/Isar 替换 JSON，支持万级数据快速检索
- **条码/OCR**：扫描车牌自动定位、识别广告内容
- **多人协作**：共享牌簿、分工认领拍摄任务

## 📄 License

MIT

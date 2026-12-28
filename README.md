# 🚌 车迷牌簿 · Flutter 多端客户端（V9.5）

由 **车迷牌簿 V9.5**（单文件 HTML）移植的 Flutter 多端应用，功能、数据格式与解析/合并规则逐条对齐 9.5 版，并针对移动端 / 桌面端重做交互与视觉。

## ✨ 功能（对齐 V9.5）

- **车辆操作弹层**：点击卡片打开，4 个状态按钮（未拍 / 已拍原色 / 已拍广告 / 待重拍）、广告内容、备注、保存、删除；「下一台未拍」在同筛选范围内驱动拍摄流程。
- **两级多级树分组**：按线路 / 车型 / 公司 / 地区分组，自动叠加子级（地区→线路→车型、车型→线路、公司→线路、地区→公司）；分组头带迷你进度条；全部地区筛选时先按地区分组。
- **状态多选筛选**：进度卡的状态构成可点击筛选（多选 OR）；「未分配线路」提示条一键筛选待分配车辆。
- **进度卡**：无筛选显示「总体拍摄进度」，有筛选显示「当前筛选进度」。
- **智能导入（移植 9.5 parseRawText）**：
  - 支持制表符表格与自由文本，自编在车牌左右均可识别；`M123/E45/B7` 等结构化线路不再误判为自编号；
  - 自动识别车牌字母对应城市（粤A→广州、粤B→深圳、粤E/X/Y→佛山…）；规范化「场内」前缀、中点、空格；
  - 输入防抖实时预览（新增 / 更新 / 未识别 / 线路待分配 + 前 80 行明细）；公司输入带完整字典联想；
  - 唯一键为「自编号（无则车牌）| 地区」，避免不同地区同自编号误合并；文本导入保留原拍摄进度、广告与备注。
- **公司字典扩充**：广州 / 深圳 / 佛山 / 港澳共 80 条简写→全称映射；完整公司名优先原样保留，避免子串误映射。
- **数据管理**：
  - 统计概览（总体进度 + 按地区/状态/公司/车型聚合，前 8 名 + 其余计数）；
  - 一键修复历史数据（剥离车型括号 → 补公司 → 公司名映射 → 补默认值）；
  - 导出 Excel(CSV，UTF-8 BOM) / JSON（筛选时可选「全部数据 / 仅筛选结果」）；导入 JSON 先预览新增/更新/保留进度数再确认；
  - 自动备份快照（5 分钟间隔、保留最近 5 份）与恢复（合并时保留较新的拍摄状态）；
  - 按车型 / 地区 / 当前筛选批量删除、清空全库（危险操作二次确认）。
- **UI**：Material 3 靛蓝主题、深色模式自适应、响应式卡片网格（1–4 列）、可折叠分组带进度条、底部导入面板、统计/操作面板、外部资源快捷入口。
- **本地持久化**：存储键 `busData_v9`（自动迁移旧版 `busData_v8` / `busData_v6`）。
  - **Web**：直接读写浏览器 `localStorage` 的原始键，与 HTML 版 9.5 使用**同一套键**；同源部署时两边数据直接互通（`busData_v9`、`busExpand_v9`、`busBackup_v9`、`busBackupMeta_v9`）。
  - **Android / iOS / macOS / Windows / Linux**：`shared_preferences`；与 Web 版通过 JSON 导入/导出互通。

## 📱 支持平台

| 平台 | 产物 | 备注 |
|------|------|------|
| Android | 分 ABI 独立产物（arm64-v8a / armeabi-v7a / x86_64）+ AAB | 每个 ABI 单独 artifact 与 Release 资产 |
| iOS | `.ipa`（arm64，未签名） | iOS 仅 arm64，无可拆 |
| macOS | `.zip`（arm64） | GitHub runner 为 Apple Silicon；x86_64 Mac 可用 Rosetta 2 运行 |
| Windows | `.zip`（x64） | Flutter 对 windows-arm64 支持尚不完整 |
| Linux | `.tar.gz`（x64） | GitHub runner 为 x64，Flutter 不支持 x64→arm64 交叉编译 |
| Web | 静态站点 `.zip` | 可部署到任意静态托管 |

## 🚀 本地构建

```bash
flutter pub get
flutter test                 # 25 个测试：解析/合并/唯一键/树/筛选/持久化/Widget 冒烟
dart analyze
flutter build apk --release --split-per-abi   # Android 分 ABI
flutter build web --release                   # Web（直接 localStorage 互通）
flutter run -d <device>
```

## 🤖 CI/CD

`.github/workflows/build.yml` 在推送到 `main` 或打 `v*` tag 时自动构建全部平台并上传 Artifacts；打 tag 时额外创建 GitHub Release 并附上所有产物。

- **Beta 通道**：Actions → Build Multi-Platform → Run workflow → 勾选 `beta`（默认勾选）。版本号加 `-beta`、独立 build-number、发布为 GitHub prerelease。
- **正式版**：推送 `v*` tag，发布稳定 Release。
- Android release 签名：CI 内用 `keytool` 临时生成 keystore（可在仓库 Secrets 配置 `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_PASSWORD`），**不提交任何密钥到仓库**。
- 本地如需 release 签名，设置环境变量 `ANDROID_KEYSTORE_FILE` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`。
- 依赖：`file_picker 13.x`（SDK36 兼容）、`share_plus 13.x`、`url_launcher 6.x`、`web 1.x`（Web localStorage）。

## 🔭 后续迭代方向

- **云同步**：接入 Supabase/Firebase，多设备同步 + 冲突解决
- **拍照记录**：每台车关联实拍照片，卡片缩略图
- **统计大屏**：进度图表（趋势 / 完成率）、Excel 多表导出
- **离线优先架构**：drift/Isar 替换 JSON，支持万级数据快速检索
- **条码/OCR**：扫描车牌自动定位、识别广告内容
- **多人协作**：共享牌簿、分工认领拍摄任务
- **导出/导入 CSV 回环**：目前 CSV 仅导出，可加 CSV 导入
- **操作撤销**：批量删除/清空后的撤销（当前依赖自动备份）

## 📄 License

MIT

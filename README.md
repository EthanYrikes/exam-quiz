# EXAM

> **EXAM · 多书题库刷题 App**
> Android 7.0+ · 305 题 · 全库教材辨析 · 完全离线 · 新中式「宣纸朱砂」

<p align="center">
  <img src="docs/screenshots/01-home.png" width="200" alt="首页" />
  <img src="docs/screenshots/20-bookshelf.png" width="200" alt="书架" />
  <img src="docs/screenshots/05-review.png" width="200" alt="今日温故" />
  <img src="docs/screenshots/06-rating.png" width="200" alt="评题" />
</p>

<p align="center">
  <img src="docs/screenshots/23-explanation-entry.png" width="250" alt="解析入口" />
  <img src="docs/screenshots/21-explanation.png" width="250" alt="教材辨析" />
  <img src="docs/screenshots/22-explanation-more.png" width="250" alt="逐项辨析" />
</p>

<p align="center">
  <a href="https://github.com/EthanYrikes/exam-quiz/releases/latest"><b>下载 APK</b></a>
  ·
  <a href="docs/记忆环说明.md">记忆环说明</a>
  ·
  <a href="docs/DESIGN_SYSTEM.md">设计系统</a>
</p>

---

## 这是什么

一个可以按书切换的离线刷题应用。当前内置《习近平新时代中国特色社会主义思想概论》305 道客观题：单选 157 / 多选 74 / 判断 74；后续可按统一格式加入其他科目。

不是游戏化刷题器，而是一本可以随身携带的“批注本”：宣纸底、宋体题干、朱砂印章、竹青判对；全部功能离线运行，不申请网络权限。

## 功能

- **书架 / 多书**：当前内置《习近平新时代中国特色社会主义思想概论》；书目可切换，每本书独立保存练习、错题、收藏、记忆调度、统计与模考记录。后续按 [多书题库导入说明](docs/多书题库导入说明.md) 添加其他科目。
- **今日温故**：到期复习 + 今日新学，先复习后新学；每日题数可自定义（复习 5–100、新学 0–50，可直接输入或按 5 题步进）。
- **三档评题**：忘记 / 模糊 / 认识，SM-2 lite 安排下一次复习；忘记的题当天再出现一次。
- **记忆状态错题本**：待复习 / 巩固中 / 已掌握 / 熟知；答对拉长间隔，只有「熟知」才退出复习。
- **练习**：全部 / 单选 / 多选 / 判断；顺序或随机 10/20/50/全部；即答即判。
- **教材辨析**：首页有「教材辨析 · 全库 305 题」入口；答完题、评题页、回顾页都能打开选项级解析，正确项给教材依据，错误项给错因标签。全库 305 题均已接入；J029 标“待核对”，其余为“教材已核”。
- **模考**：20 / 50 / 100 题，30 / 60 / 120 分钟；答题卡、标记、未答提醒、自动交卷。
- **成绩与回顾**：百分制得分、评级、分题型正确率、逐题回顾、错题与未答回顾。
- **统计**：记忆持久度五档、未来 7 天到期、正确率、连续学习、近七日、分题型掌握、模考记录。
- **搜索 / 收藏**：题干与选项全文检索，关键词朱砂高亮。
- **离线**：无网络权限，所有学习数据仅存本机。

## 记忆环

参考墨墨背单词的「间隔重复」交互，但没有复制签到、组队、词书、上限等外围功能。

| 反馈 | 调度 |
|---|---|
| 忘记 | 间隔归零、当天到期；本场隔 4–6 题再出现；lapse +1，ease −0.2 |
| 模糊 | 间隔 ×1.2；本场隔 8–10 题再出现；ease −0.15 |
| 认识 | 1 天 → 3 天 → 间隔 × ease；ease 微增 |

- 只有当天第一次反馈影响长期间隔；同一天重复出现只影响本场队列。
- 旧数据自动迁移：旧错题 → 今天到期；旧答对 → 3 天后；旧已掌握 → 熟知。
- 详细规则与数据字段见 [docs/记忆环说明.md](docs/记忆环说明.md)。

## 技术栈

- Flutter 3.47.5 / Dart 3.13.4
- `ChangeNotifier` + `InheritedNotifier`；无第三方状态库
- `shared_preferences` 单键 JSON 持久化
- 字体：Noto Serif SC / Noto Sans SC（子集化，SIL OFL 1.1）
- 无网络、无统计 SDK、无广告 SDK

```text
lib/
  core/       设计令牌、主题、页面转场
  models/     题目、答题记录、记忆调度
  data/       题库资源、本地存储
  state/      AppState / AppScope
  screens/    首页、今日温故、答题、模考、成绩、错题、统计、设置、搜索
  widgets/    纸背景、印章、选项、答题卡、图表
assets/
  books.json   书目清单
  books/       每本书一个题库 JSON + 可选解析 JSON
  fonts/       四个字体子集 + OFL
  images/      可平铺宣纸纹理
```

> `assets/questions.json` 是 v1.0.2 的历史备份，不参与打包；现行题库在 `assets/books/`。

## 构建

需要 Flutter 3.47+、Android SDK 36、JDK 17。

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

输出：

- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- `build/app/outputs/flutter-apk/app-release.apk`（通用包，`flutter build apk --release`）

### 签名

仓库**不包含** release keystore 与口令。本地构建时：

```bash
cp android/key.properties.example android/key.properties
# 填入自己的 keystore 信息
```

如果 `android/key.properties` 不存在，`release` 会回退到 debug 签名，方便任何人先跑起来。

## 测试

```text
flutter analyze   No issues found
flutter test      57 / 57 passed
```

测试覆盖：题库加载、多书数据隔离、旧数据迁移、自定义每日题量、单选/多选/判断判分、模考路由、评题页、SM-2 lite 间隔、当天只算一次、今日队列、错题状态、小屏适配。

## 题库说明

- 题目来自课程提供的 `2026春题库《习近平新时代中国特色社会主义思想概论》.docx`。
- 文档卷首写 360 + 180 + 180（720 题），正文实际只有 **305 题**；题号在 1–360 之间跳号 415 个，docx 无表格、文本框、脚注，确认不是解析丢失。
- 6 处疑似录入错字（如“人才资料”“网路空间”“康续”“科技兴国”）**未擅自改动**，因为其中“科技兴国”位于判断题，改动可能影响答案。详见 [docs/内容校勘报告.md](docs/内容校勘报告.md)。
- 题库没有官方解析字段。App 为全库 305 题提供「教材辨析」（非官方），正确项标教材页码，错误项标错因；J029 因题干与教材表述有差异，保留“待核对”状态。
- 如与教材或任课教师要求不一致，以教材与课堂为准。

## 文档

- [多书题库导入说明](docs/多书题库导入说明.md)
- [主题设计清单](docs/主题设计清单.md)
- [解析样例 20 题](docs/解析样例20题.md)
- [记忆环说明](docs/记忆环说明.md)
- [设计系统](docs/DESIGN_SYSTEM.md)
- [设计评审](docs/DESIGN_REVIEW.md)
- [界面文案](docs/COPY_DECK.md)
- [内容校勘报告](docs/内容校勘报告.md)
- [测试报告](docs/TEST_REPORT.md)
- [QA 报告](docs/QA_REPORT.md) / [修复记录](docs/QA_FIXES.md)
- [更新日志](CHANGELOG.md)

## 隐私

- 不申请 INTERNET 权限。
- 不收集、不上传任何个人信息。
- 答题记录、错题、收藏、模考成绩只保存在本机；卸载即清除。

## 声明

- 本项目是个人学习工具，**非官方应用**，与课程、教材出版方、学校无隶属关系。
- 题库文字与答案来自课程提供的资料，版权归原权利人；本项目仅用于学习交流，不用于商业用途。如有侵权，请联系删除。
- 代码可自由阅读、学习与修改；转载题库内容前请自行确认授权。
- 字体遵循 SIL Open Font License 1.1；Flutter 及其依赖遵循各自许可证。

## 版本

当前版本：**1.0.5（build 6）**  
APK 下载：[Releases](https://github.com/EthanYrikes/exam-quiz/releases/latest)


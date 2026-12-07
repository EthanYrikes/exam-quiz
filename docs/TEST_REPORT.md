> v1.0.3 书架/自定义题量：新增 9 个用例（自定义数量、范围夹取、数字输入、步进按钮、多书隔离、重启恢复、旧数据迁移、清空后不迁回、书架小屏适配），全量 **52 / 52 通过**。
>
> v1.0.2 记忆环：新增 13 个用例（12 个记忆 + 1 个启动），全量 43/43 通过。
>
> 交付前补测：新增「320dp 首页不溢出」「答题卡内交卷后路由替换」「单题详情只显示参考答案」3 个用例。

# 「EXAM」App 核心学习流程测试报告

- 测试日期：2026-11-18
- 测试范围：题库加载、单选/多选/判断作答、收藏、错题本、模考记录、成绩页、SharedPreferences 持久化、连续学习 streak 与近 7 日统计
- 新增测试：`test/app_flow_test.dart`，共 19 个用例
- 测试环境：Windows / Flutter 3.47.5 stable / Dart 3.13.4

## 一、测试方式

- 使用 `TestWidgetsFlutterBinding.ensureInitialized()`。
- 用 `SharedPreferences.setMockInitialValues({})` 隔离本地状态，每个用例独立初始化 `AppState`。
- 通过 `AppState()` + `await state.init()` 从真实 `assets/books/xi_gai_lun.json` 加载 305 题（已确认测试环境可读取 asset，无需改 lib）。
- 页面统一包裹为 `AppScope(state: state, child: MaterialApp(theme: JTheme.light, home: ...))`。
- 使用 `tester.view.physicalSize = Size(390 * 3, 844 * 3)`、`devicePixelRatio = 3` 模拟 390×844 手机，并在 tearDown 重置。
- 反馈动画使用固定 `pump(500ms)` 推进，不对带周期性 Timer 的考试页滥用 `pumpAndSettle`。

## 二、用例清单与结果

| 编号 | 类型 | 用例 | 覆盖点 | 结果 |
|---|---|---|---|---|
| T01 | unit | 题库：加载 305 题，三种题型数量与字段完整 | 305 题；单选 157 / 多选 74 / 判断 74；ID 唯一；题型排序；答案与选项对应；判断题两个选项 | 通过 |
| T02 | widget | 题型标签：单选题/多选题/判断题显示在题目页 | 三种 `TypeTag` 标签；多选题「可多选」提示 | 通过 |
| T03 | widget | 练习入口：显示总题量 305 与三种题型统计 | PracticeSetupScreen 显示「共 305 题」及三类数量 | 通过 |
| T04 | widget | 单选：答对后显示反馈、答案字母与教材页码 | 「回答正确」；「答案 X」；教材页码；记录 correct=1 | 通过 |
| T05 | widget | 单选：答错后显示正确答案并自动进入错题本 | 「回答错误」；正确答案文本；「已自动收入错题本」；`wrongCount`/`wrongQuestions` | 通过 |
| T06 | widget | 多选：漏选判错 | 只选一项时「已选 1 项」；确认后判错并进错题本 | 通过 |
| T07 | widget | 多选：选齐全部正确选项才判对 | 选齐后「回答正确」；记录 correct=1；错题本不增加 | 通过 |
| T08 | widget | 判断：显示正确/错误两个选项，√ 映射为正确 | 仅两个选项；√ → A；点「正确」判对；答案显示 A | 通过 |
| T09 | widget | 判断：× 映射为错误选项 | × → B；点「错误」判对；答案显示 B | 通过 |
| T10 | widget | 收藏切换后计数变化，并可从收藏列表读到 | 书签图标切换；`favoriteCount` 1→0→1；收藏夹出现题干、「已收藏」与正确答案 | 通过 |
| T11 | widget | 错题本列表显示答错的题与正确答案 | 错题本计数、题干、「待订正」、正确答案、教材页码 | 通过 |
| T12 | unit | ExamSession：未答不计入正确数，但计入总分 | 20 题仅答 15 题；answered=15、correct=15、accuracy=0.75、points=75；分题型总数仍为 20 | 通过 |
| T13 | unit | recordExam：未答按错误计入错题本，ExamRecord 分数正确 | 15 对 5 未答；daily 20/15；wrongCount=5；`ExamRecord.score=0.75`、points=75 | 通过 |
| T14 | widget | 考试界面：答一题后交卷，未答按错误计入 | 答第 1 题、翻到第 2 题、交卷确认；成绩 50；ExamRecord 2 题 1 对；未答题进错题本 | 通过 |
| T15 | widget | 成绩页：得分、评级与未答统计 | 显示 75 分、「及格」、答对 15、未答 5 | 通过 |
| T16 | unit | 答题记录、收藏与模考成绩在重启后保留 | `recordAnswer` 后新建 `AppState` 重新 init；attempts/correct/lastAt/favorite/exam/daily 全部恢复 | 通过 |
| T17 | unit | 连续三天有作答时 streak 为 3，last7Days 对齐 | streak=3；today 计数；近 7 日第 4/5/6 天有数据、空隙为 0 | 通过 |
| T18 | unit | 今天未作答但昨天有记录时，streak 从昨天起算 | streak=1；今天为空、昨天有记录 | 通过 |
| T19 | unit | 中断一天后 streak 重新起算 | 仅前天有记录时 streak=0；今天作答后 streak=1 | 通过 |

**结果汇总：新增 19 个用例，通过 19 个，失败 0 个。**

同时执行全量测试：`flutter test`，共 27 个用例（新增 19 + 既有 8）全部通过。

## 三、命令

```powershell
cd C:\Users\longk\Desktop\task\jidi_app

# 新增测试
flutter test test/app_flow_test.dart

# 全量测试
flutter test

# 只读静态分析
flutter analyze
```

`flutter analyze` 当前无问题（No issues found）。

## 四、v1.0.3 新增用例

| 编号 | 类型 | 用例 | 覆盖点 | 结果 |
|---|---|---|---|---|
| B01 | unit | 自定义数量支持任意整数，并夹在安全范围内 | 37/23 生效；999→100、1→5、-5→0、999→50 | 通过 |
| B02 | unit | 旧版本保存的超范围数量会在读取时纠正 | `AppSettings.fromJson` 夹取；缺省 20/10 | 通过 |
| B03 | widget | 设置页可以点数字直接输入，并拦截非法值 | 数字键盘；999 报错且不落库；42 生效 | 通过 |
| B04 | widget | 加减按钮按 5 题步进，且不会越过边界 | 10→15→10；边界禁用 | 通过 |
| B05 | unit | 切换书目后，练习、错题、收藏和计划互不串数据 | 两书独立 records；全局计划保留 | 通过 |
| B06 | unit | 上次读的书在重启后恢复 | `jidi_current_book_v1` 持久化 | 通过 |
| B07 | unit | 旧版单书数据迁移到《概论》书目 | `jidi_state_v1` → `jidi_state_v2_xi_gai_lun` | 通过 |
| B08 | widget | 书架在 320dp 小屏不溢出 | 320×640；标题/页码/进度不溢出 | 通过 |
| B09 | unit | 清空《概论》记录后，旧版数据不会在重启时迁回 | 清空时移除 legacy key | 通过 |

## 五、未覆盖风险

1. **自动交卷未覆盖**：T14 覆盖手动交卷；考试倒计时归零自动交卷、最后一秒边界、自动交卷后的成绩标记未测试。
2. **考试辅助功能未覆盖**：退出考试确认、答题卡跳题、题目标记待查、左右滑动翻页、选题后取消选择等交互未测试。
3. **错题本维护未覆盖**：从错题本移出、清空错题本、从收藏夹取消收藏、按题型筛选未测试。
4. **其他页面未覆盖**：首页、RootShell 底部导航、搜索、设置、统计页、关于页等不在本次核心流程范围。
5. **真实持久化差异**：持久化测试使用 `SharedPreferences` mock，未验证 Android/Windows 平台真实落盘、进程被杀后的恢复、旧版本 JSON 迁移与损坏数据兜底。
6. **视觉与字体**：widget 测试不校验真实字体、图片纹理、亮暗对比与 golden 截图；测试环境字体与真机存在差异。
7. **时间边界**：streak / last7Days 依赖 `DateTime.now()` 与本地时区，极端跨午夜运行时理论上有波动；持久化用例使用固定 2026-11-18 时间。
8. **题库内容耦合**：用例固定断言 305/157/74/74；若 `assets/books/xi_gai_lun.json` 内容变更，需同步更新期望值。
9. **产品语义待确认**：`recordExam` 会把未作答题目按错误调用 `record.apply`，因此 `attempts` 也加 1。表现为模考未答 5 题时 `state.answeredCount`/`totalAttempts` 仍为 20，首页「已作答」进度可能高于实际作答数。这与当前「未答按错误计」的设定一致，测试按现状断言，建议产品侧确认该统计口径。

## 六、结论

核心学习流程的真实题库加载、三类题型判分、错题本、收藏、20 题模考记录、成绩页、重启持久化与连续学习统计均已有稳定自动化覆盖；v1.0.3 的书架/多书隔离、自定义每日题量、旧数据迁移与清空防回流也已覆盖，全量 52 / 52 通过；未发现需要修改产品代码才能通过的缺陷。

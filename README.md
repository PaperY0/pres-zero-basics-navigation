# PRES：零基础项目学习导航

PRES（Project Readability & Engineering Skills）是面向完全零基础学习者的 AI 陪练 Skill。它把用户已有的真实项目变成一条可执行、可恢复的学习路线：先侦察项目，再建立能力地图，逐课解释与练习，最后用状态记录帮助你从上次停下的位置继续。

作者：文书颖

## 适用场景

你可以直接说：

- “我是零基础，带我读懂这个项目，从哪里开始？”
- “扫描当前项目并生成学习路线。”
- “继续上次的课程，告诉我下一步。”
- “复习我卡住的概念，并给我一道练习题。”

首次使用时提供项目目录（或明确当前工作目录）。PRES 只读取必要的目录和文本文件，生成物放在项目同级的 `PRES-learning/<项目名>/`，不会改写项目源码。

## 输出与断点续学

一次完整导航会产生项目画像、能力树、课程计划和课程记录。核心状态文件为 `PRES-learning/<项目名>/state.json`，记录当前阶段、课程、能力掌握度、阻塞点、下一步和产物校验信息。关闭对话后再次调用“继续学习”，PRES 会从 `state.json` 恢复；若状态损坏，则按学习记录、课程计划、能力树的顺序重建，不让进度丢失。

状态阶段包括 `not-started`、`scouting`、`route-ready`、`learning`、`review`、`mastered`，以及信息不足、降级和待重建等恢复阶段。每次完成操作都会更新 `nextAction` 与时间戳。

## 隐私、安全与离线边界

- **不上传**源码、密钥或学习记录；PRES 不主动联网，也不调用第三方服务。
- 扫描会跳过 `.git`、依赖、构建缓存、二进制和疑似密钥文件，并限制文件数量与大小。
- 输出会对环境变量、令牌、私钥等敏感内容脱敏；示例和日志不包含真实凭据。
- Skill 不自动修改用户项目、不执行安装/部署命令；所有建议由用户确认后自行操作。

## 异常与恢复

- 单文件读取失败：记录警告，继续生成部分项目画像。
- 没有 `package.json` 或无法识别框架：按目录、扩展名和入口线索生成通用路线，并标注“技术栈待确认”。
- 项目过大：先生成摘要索引，再按需深入，避免上下文爆炸。
- 状态 JSON 损坏：从 `LEARNING-RECORDS/`、`COURSE-PLAN.md` 和能力树重建；都不可用时进入 `rebuild-required`，只询问必要信息，不猜测进度。
- 无法写入 `PRES-learning`：保留聊天中的课程结果，提示修复目录权限后重试。

## 目录与主题化课程卡片

课程 HTML 使用项目可检测到的主色和背景作为 CSS 变量，配合苹果风格毛玻璃卡片。窄屏下“下一步、练习反馈、文件详情”会变成可拖拽感的底部弹出卡片；无法读取项目样式时回退到中性暖色主题并明确标注。

每个项目的 `lessons/assets/` 还会携带课程所需的 `lesson-styles.css`、`quiz.css` 和
`quiz.js`。课程 HTML 只引用这些本地相对资源，因此复制或分享整个学习目录时不会
依赖 Skill 安装目录，也不会出现样式或 quiz 资源 404。

## 本地验证与打包

在 Skill 根目录执行验证器：

```powershell
pwsh -NoProfile -File .\scripts\validate_skill.ps1
```

验证通过后，在 Skill 根目录的上一级生成提交包（避免 ZIP 套 ZIP）：

```powershell
Compress-Archive -Path .\* -DestinationPath ..\pres-zero-basics-navigation.zip -Force
```

将 `pres-zero-basics-navigation.zip` 上传到赛事页面的“作品提交”入口；不要绕过赛事页面直接上传到 SkillHub。

## 示例

`examples/zero-basics-project/` 提供一个不含真实项目数据的断点续学状态样例，可用于检查导入和恢复逻辑。

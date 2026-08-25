# 学习状态管理指南

PRES 不只是教课。它管理用户从零到独立开发的完整学习状态。状态是导航索引，不是源码缓存；版本化后可安全升级和重建。

## Canonical state.json 契约

文件位置固定为项目父目录下的 `<project-parent>/PRES-learning/<project-name>/state.json`，UTF-8 JSON，禁止绝对路径和源码正文。顶层字段必须存在：

```json
{
  "schemaVersion": 1,
  "skillVersion": "pres-1.0.0",
  "phase": "not-started",
  "currentLesson": null,
  "abilities": { "<ability-id>": { "status": "not-started", "mastery": 0, "lastReviewedAt": null } },
  "blockers": [],
  "nextAction": "开始项目侦察",
  "artifacts": { "root": "<project-parent>/PRES-learning/<project-name>/", "files": [], "checksums": {} },
  "updatedAt": "2026-01-01T00:00:00Z"
}
```

`phase` 只能是以下九个值（大小写和连字符必须保持一致）：`not-started`、`scouting`、`route-ready`、`learning`、`review`、`mastered`、`needs-input`、`degraded`、`rebuild-required`。能力 `status` 使用同一组核心状态（异常时可标记 `review`），`mastery` 为 0–100 整数。新增字段必须递增 `schemaVersion`，旧版本先迁移再读取。

`artifacts.root` 和 `artifacts.files` 均解析到项目父目录下的 `PRES-learning/<project-name>/`，与待学习项目同级；不得使用项目目录内的子路径。`updatedAt` 为必需的 ISO-8601 UTC 时间；实现可额外写入 `createdAt`、`lastScannedAt` 等扩展字段，但不得删除必需字段。

## 阶段转换

| 当前阶段 | 触发条件 | 下一阶段 |
|---|---|---|
| not-started | 开始扫描 | scouting |
| scouting | 获得最低项目画像 | route-ready；信息不足则 needs-input/degraded |
| route-ready | 课程路线写入成功 | learning |
| learning | 一课输出完成 | review |
| review | 复习达标且无阻塞 | learning 或 mastered |
| 任意 | 用户信息不足 | needs-input |
| 任意 | 扫描部分失败但仍可分析 | degraded |
| 任意 | 状态无法重建 | rebuild-required |

## 启动恢复顺序

1. 校验 JSON、`schemaVersion`、阶段枚举和路径安全性。
2. 若失败，读取最近的 `LEARNING-RECORDS/*.md`，提取已掌握能力、阻塞点和最近课程。
3. 再读取 `COURSE-PLAN.md` 与 `ABILITY-TREE.md` 补齐路线和能力键。
4. 写出新的 `state.json`，保留可恢复字段并设置 `nextAction`。
5. 三处都不可用时进入 `rebuild-required`，只请求必要信息，不猜测学习进度。

每次执行结束都必须更新 `updatedAt`、`nextAction` 和相关 `artifacts`；写入失败时保留聊天结果并报告权限问题。

---

## 学习状态文件

当用户开始学习一个项目时，在 skill workspace 下创建项目专属的学习状态目录：

```
<project-parent>/PRES-learning/<project-name>/
├── MISSION.md              ← 学习目标（为什么要学）
├── NOTES.md                ← 用户偏好 + 教学笔记
├── COURSE-PLAN.md          ← 8 阶段完整课程计划
└── LEARNING-RECORDS/       ← 每课后的学习记录
    ├── 0001-lesson-01.md
    ├── 0002-lesson-02.md
    └── ...
```

---

## MISSION.md 模板

```markdown
---
name: learn-fullstack-via-<project>
description: <一句话学习目标>
status: active
---

## 学习目标

我要通过 <项目名> 项目，学会自己能独立设计、开发、部署一个完整产品。

## 当前水平

- 编程经验：<零基础/了解 HTML CSS/能写简单页面/...>
- 想做但还不会：<具体能力>
- 最终目标：<看懂代码/能改代码/能自己设计系统>

## 学习风格

- [x] 要知道"为什么"，不是"怎么做"
- [x] 喜欢生活类比
- [x] 中文教学
- [ ] 喜欢快节奏
- [ ] 喜欢详细展开各项
```

### 为什么需要 MISSION.md？

- 每一课都对准学习目标，不会偏离
- 用户目标变了，MISSION.md 更新，课程方向跟着变
- 没有目标的教就像没有目的地导航——永远到不了

---

## NOTES.md 格式

```markdown
## 用户偏好

- 节奏：<慢/中/快>
- 最喜欢的类比类型：<快递/餐厅/仓库/...>
- 卡住的地方：<哪些概念理解困难>
- 已经掌握：<哪些概念轻松理解>

## 教学笔记

- <特定的教学策略>
- <需要避开的讲法>
```

---

## LEARNING-RECORDS 格式

每个文件命名：`<序号>-lesson-<课号>.md`

```markdown
# Learning Record: Lesson XX — <课程标题>

## 学了什么
<3-5 句话总结核心内容>

## 理解了什么
- [x] <概念1> — 能用生活类比解释
- [x] <概念2> — 知道在项目哪个文件
- [ ] <概念3> — 还模糊

## 还不理解什么
- <具体困惑>
- <原因分析>

## 下一课应该教什么（最近发展区）
- 当前能力等级：Lv.X
- 下一个该学的：<具体内容>
- 原因：<为什么这个时机合适>

## 检索练习记录
| 问题 | 回答 | 准确度 |
|------|------|--------|
| <上节课回顾问题1> | <用户回答> | ✅/⚠️/❌ |
| <上节课回顾问题2> | <用户回答> | ✅/⚠️/❌ |
```

---

## 最近发展区计算

### 如何判断用户当前水平

读取 LEARNING-RECORDS 中最近的记录：
1. 用户理解了哪些概念？（✅标记的）
2. 用户卡在哪里？（❌和⚠️标记的）
3. 用户下一个需要的是什么能力？

### 选择下一课内容

```
用户已掌握的 ────→ 最近发展区（下一课）────→ 还不能学的
   ✅✅✅               🎯               ❌❌❌
```

下一课必须是"用户差一点点就能够到"的——不是已经会的，也不是完全够不到的。

---

## 检索练习（Retrieval Practice）

### 时机

- 每节新课的开头
- 第 5 课、第 10 课、第 15 课做跨课综合复习

### 问题设计

每节课的⑬步骤生成 3 个回顾问题：

1. **概念回忆题**：用自己的话解释上一课的核心概念
2. **生活类比题**：用日常场景重新解释那个概念
3. **后果推理题**：如果删掉那个模块，项目会发生什么

### 反馈标准

| 回答质量 | 判定 | 下一步 |
|---------|------|--------|
| 能用自己的话准确解释 | ✅ 已掌握 | 可以学新课 |
| 大致对，但细节模糊 | ⚠️ 部分掌握 | 快速回顾核心点再继续 |
| 理解有误或说不出来 | ❌ 未掌握 | 重新教这一课，不能继续 |

---

## 间隔复习（Spaced Review）

每 5 节课后，插入一次跨课复习：
- 把前 5 课的核心概念串成一个数据流故事
- 让用户画出完整的架构图（从记忆里，不看着画）
- 标注哪些概念之间有关联（例如 Repository 依赖 Database，Store 依赖 Repository）

# 提交前检查清单

作者：文书颖

## 结构验证

- [x] `SKILL.md` frontmatter 的 `name` 与提交页面名称一致（`pres`）
- [x] `references/`、`assets/`、`scripts/` 引用路径存在且为相对路径
- [x] 课程模板使用 `lessons/assets/` 的本地相对引用，不依赖 Skill 安装目录
- [x] Skill 根目录没有嵌套 ZIP、绝对路径或越级路径

## 内容验证

- [x] 七步课程模板、四层解释输出和练习/quiz 规则完整
- [x] `state.json` 包含版本、阶段、课程、能力、阻塞点、下一步、产物和 `updatedAt`
- [x] 示例能演示断点续学，且不含真实项目数据

## 视觉验证

- [x] 课程 HTML 使用项目主色 CSS 变量，读取失败时有中性主题回退
- [x] 桌面端毛玻璃卡片与现有主样式协调
- [x] 窄屏下下一步、练习反馈、文件详情以移动底部弹出卡片呈现
- [x] 课程共享资源（`lesson-styles.css`、`quiz.css`、`quiz.js`）有复制说明并可随课程目录迁移

## 提交与安全验证

- [x] 运行 `powershell -NoProfile -File .\scripts\validate_skill.ps1 -SkillRoot . -ZipPath ..\pres-zero-basics-navigation.zip`，七类检查全部 PASS
- [x] 扫描结果无密钥、令牌、私钥、个人路径或源码正文泄漏
- [x] ZIP 可解压并包含唯一 `SKILL.md`，且 ZIP 位于 Skill 根目录外
- [x] 仅通过赛事页面“作品提交”上传；README 已说明“不上传”隐私边界

## 打包命令

```powershell
Compress-Archive -Path .\* -DestinationPath ..\pres-zero-basics-navigation.zip -Force
```

## 最终验收证据（2026-07-12）

- 包路径：`<SKILL_PARENT>\pres-zero-basics-navigation.zip`（约 58 KB；即 Skill 目录外的 `..\pres-zero-basics-navigation.zip`）
- 归档检查：唯一 `SKILL.md` 位于 ZIP 根目录；包含 `assets/`、`references/`、`scripts/`、`examples/` 和 README；不含 `.git`、`.superpowers`、`docs/superpowers/plans`、嵌套 ZIP。
- 验证器结果：`frontmatter PASS`、`paths PASS`、`extensions PASS`、`secrets PASS`、`lesson-structure PASS`、`theme PASS`、`package PASS`。

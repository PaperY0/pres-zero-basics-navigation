# 主题注入与 Skill 提交验证

PRES 的课程页面保持项目自身视觉语言，同时提供安全的默认主题。生成 HTML 时应将项目扫描得到的主色、背景渐变和前景色写入 `:root` 的 CSS 变量：`--project-accent`、`--project-bg-gradient`、`--project-ink`、`--project-card`。没有可读样式文件时使用中性暖色回退值，不猜测不存在的品牌色。

移动端课程操作使用底部弹出卡片（bottom sheet / drawer）。弹出层必须在窄屏媒体查询中可见、可关闭且不遮挡主要阅读内容；桌面端仍保留原有玻璃卡片布局。建议使用 `backdrop-filter`、透明边框与高对比文字，并提供不支持毛玻璃时的纯色回退。

## 发布前验证

在 Skill 根目录执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\validate_skill.ps1 `
  -SkillRoot . `
  -ZipPath ..\pres-zero-basics-navigation.zip
```

脚本输出七个分类：`frontmatter`、`paths`、`extensions`、`secrets`、`lesson-structure`、`theme`、`package`。每项显示 `PASS` 或 `FAIL` 及可修复的文件路径；全部通过时退出码为 0，任一项失败时退出码为 1。脚本以严格 UTF-8 读取文本，跳过 `.git` 与 `.superpowers`，不会回显文件内容。

验证器会检查：

- `SKILL.md` frontmatter 的合法 slug（本 Skill 为 `pres`）和 description；
- 相对路径、越级路径和绝对路径引用；
- 指南完整扩展名白名单（文档、配置、源码、图片及 Office），并允许无扩展名 `.gitignore`；
- 私钥、云密钥和非占位 API token 模式（示例请使用 `<YOUR_API_KEY>`）；
- 7 步课程模板、四层输出、五题 quiz 钩子和 Markdown/HTML 双格式参考文件；
- 项目主题变量、毛玻璃效果、响应式媒体查询和移动弹出卡片选择器；
- 文本 NUL 字节、严格 UTF-8 SVG，以及 PNG/JPEG/GIF/WEBP/PDF/ICO 文件签名；ZIP 内文本和 SVG 也会扫描；
- ZIP 总大小（不超过 100 MB）、单条目（不超过 10 MB）、条目数量（不超过 500）、`SKILL.md` 是否存在、路径安全、允许扩展名及嵌套 ZIP。

失败修复后重复运行命令。提交前确认 ZIP 位于 Skill 目录外，Skill 根目录内不包含 ZIP 或真实密钥。

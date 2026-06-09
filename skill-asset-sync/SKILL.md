---
name: skill-asset-sync
description: >-
  将 Cursor Agent Skill 从分散路径同步到个人 GitHub 技能库并积累资产。当用户说「把 xxx skill 传到 xxx」、
  「同步 skill 到 github」「上传 skill」「积累 skill」「publish skill」「skill 推到远程」、
  或指定 skill 名称与 GitHub 仓库/路径时使用。读取 ~/.cursor/skill-sync.config.json 获取默认 hub 与 remote。
---

# Skill 资产同步

帮用户把 skill **从任意来源 → 本地 hub → GitHub 远程**，形成可积累的 personal skill library。

## 配置文件（先读）

```
~/.cursor/skill-sync.config.json
```

| 字段 | 含义 |
|------|------|
| `hubPath` | 本地真源目录，默认 `~/agent-skills` |
| `defaultRemote` | 默认 git remote URL（可为空，用户指定时覆盖） |
| `defaultBranch` | 默认分支，通常 `main` |
| `symlinkToCursor` | 同步后是否链到 `~/.cursor/skills/` |
| `cursorSkillsPath` | Cursor 个人 skill 目录 |

**用户未给 remote 时**：只同步到本地 hub + commit；**只有用户明确说 push/传到 github 且 remote 可用时才 push**。

---

## 触发语句解析

用户说法示例 → 解析结果：

| 用户说 | skill 名 | 目标 |
|--------|---------|------|
| 把 `fullstack-ai-app-architecture` skill 传到 github | fullstack-ai-app-architecture | defaultRemote 或 hub 已有 remote |
| 把 popia 的 yoda-bridge skill 传到 `sure/agent-skills` | yoda-bridge | github.com/sure/agent-skills |
| 同步 `~/.cursor/skills/foo` 到 hub | foo | hubPath |
| 上传 skill，`/path/to/project/.cursor/skills/bar` | bar | 源路径显式 |

### 源路径解析顺序

1. 用户给的**绝对/相对路径**（含 `.cursor/skills/{name}`）
2. `~/.cursor/skills/{name}/`
3. 当前项目 `{workspace}/.cursor/skills/{name}/`
4. `~/.agents/skills/{name}/`（Skills CLI 安装的，复制而非移动 symlink 目标）

### 目标解析顺序

1. 用户给的 GitHub URL / `owner/repo` / `git@github.com:owner/repo.git`
2. `skill-sync.config.json` 的 `defaultRemote`
3. 仅本地 hub（`hubPath`），不 push

---

## 执行流程（逐步）

```
Task Progress:
- [ ] 1. 读 config
- [ ] 2. 定位源 skill 目录（必须含 SKILL.md）
- [ ] 3. 复制到 hubPath/{skill-name}/
- [ ] 4. 更新 hub README 技能索引表
- [ ] 5. git add / commit（中文或英文 commit message）
- [ ] 6. 若用户要求 push → git push
- [ ] 7. 若 symlinkToCursor → ln -sf hub/{name} → ~/.cursor/skills/{name}
- [ ] 8. 向用户报告：源路径、hub 路径、commit hash、remote URL（若 push）
```

### Step 3 复制规则

- 复制**整个 skill 目录**（SKILL.md + reference.md + examples.md + scripts/ 等）
- 跳过 `excludePatterns` 中的文件
- **不要**复制 `.git`、不要改 skill 内 `name` frontmatter（除非用户要求重命名）
- 若 hub 已存在同名 skill：**覆盖前告知用户**，或用户说「合并/更新」则直接覆盖

### Step 4 更新 README

在 `hubPath/README.md` 的 **Available Skills** 表格增/改一行：

```markdown
| [{skill-name}](./{skill-name}/) | {description 首句} | `@skill-name` |
```

`description` 从源 `SKILL.md` frontmatter 提取。

### Step 5 Commit message 格式

```
skill: add {skill-name}

来源: {sourcePath}
```

或更新时：

```
skill: update {skill-name}

来源: {sourcePath}
```

### Step 6 Push

- 需要 `git_write` + `network` 权限
- hub 无 remote：提示用户 `git remote add origin <url>` 或更新 config 的 `defaultRemote`
- **绝不 force push**

### Step 7 Symlink

```bash
ln -sf "{hubPath}/{skill-name}" "{cursorSkillsPath}/{skill-name}"
```

若原为目录非链接，先备份或询问用户。

---

## Hub 仓库初始化（hub 无 git 或 git 损坏时）

```bash
cd "{hubPath}"
git init -b main
git add .
git commit -m "chore: init skill hub"
# 用户提供了 remote 时：
git remote add origin "{remoteUrl}"
git push -u origin main
```

---

## 可选：用脚本加速

```bash
~/.cursor/skills/skill-asset-sync/scripts/sync-skill.sh \
  --name fullstack-ai-app-architecture \
  --from ~/.cursor/skills/fullstack-ai-app-architecture \
  --push
```

脚本读同一 config；Agent 可直接调用脚本或逐步手动执行。

---

## 反模式

- 不要改 `~/.cursor/skills-cursor/`（Cursor 内置）
- 不要无确认删除用户源 skill（只复制）
- 不要 push 含 secret 的文件（.env、credentials）
- 不要把 Popia **业务契约** skill（如 yoda-bridge）当个人 skill 上传，除非用户明确要求脱敏/泛化

---

## 完成后回复模板

```markdown
已同步 skill **{name}**

- 来源：`{source}`
- 本地 hub：`{hubPath}/{name}/`
- Cursor 链接：`{cursorSkillsPath}/{name}` → hub（symlink）
- Git：`{commitHash}` {pushed ? '已 push 到 {remote}' : '仅本地 commit，未 push'}

下次安装：`git clone {remote} ~/agent-skills && ln -sf ~/agent-skills/{name} ~/.cursor/skills/{name}`
```

---

## 默认远程（已配置）

```
git@github.com:Mrsure0324/agent-skills.git
```

本地 hub：`~/agent-skills`。用户说「传到 github / agent-skills」即 push 到此仓库。

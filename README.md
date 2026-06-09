# Agent Skills

个人 Cursor Agent Skills 库，远程：`git@github.com:Mrsure0324/agent-skills.git`

## Available Skills

| Skill | Description | 使用 |
|-------|-------------|------|
| [fullstack-ai-app-architecture](./fullstack-ai-app-architecture/) | 全栈 AI 应用架构（UI + 后端 + Agent），源自 Popia Creator | `@fullstack-ai-app-architecture` |
| [frontend-autopilot](./frontend-autopilot/) | Figma + API 文档 + 交互说明 → 自动生成前端代码 | `@frontend-autopilot` |
| [skill-asset-sync](./skill-asset-sync/) | 把分散的 skill 同步到本仓库并 push GitHub | `@skill-asset-sync` |

## 安装

```bash
git clone git@github.com:Mrsure0324/agent-skills.git ~/agent-skills

ln -sf ~/agent-skills/fullstack-ai-app-architecture ~/.cursor/skills/fullstack-ai-app-architecture
ln -sf ~/agent-skills/frontend-autopilot ~/.cursor/skills/frontend-autopilot
ln -sf ~/agent-skills/skill-asset-sync ~/.cursor/skills/skill-asset-sync
```

## 日常积累（一句话）

对 Cursor 说：

```
把 xxx skill 传到 github
```

或指定路径：

```
把 popia 项目的 yoda-bridge skill 传到 agent-skills
```

Agent 会读 `~/.cursor/skill-sync.config.json`，同步到 `~/agent-skills` 并 push 到本仓库。

也可手动：

```bash
~/agent-skills/skill-asset-sync/scripts/sync-skill.sh \
  --name my-skill \
  --from /path/to/my-skill \
  --push
```

## 配置

`skill-sync.config.json`（仓库内有一份，本机复制到 `~/.cursor/skill-sync.config.json`）：

```json
{
  "hubPath": "/Users/sure/agent-skills",
  "defaultRemote": "git@github.com:Mrsure0324/agent-skills.git"
}
```

## 结构

```
agent-skills/
├── README.md
├── skill-sync.config.json
├── fullstack-ai-app-architecture/
├── frontend-autopilot/
└── skill-asset-sync/
    ├── SKILL.md
    └── scripts/sync-skill.sh
```

## License

MIT

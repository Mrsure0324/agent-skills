# 业务映射示例

## 示例 A：Popia Creator（对话式创作全栈）

| 层 | 映射 |
|----|------|
| **UI** | 首页 launcher、conversation 聊天、character 编辑器、library、data 看板 |
| **Application** | conversation-state、character-api、generation-api、resource-api |
| **API** | /agent, /characters, /generation, /resources, /inspiration |
| **Agent** | mode: auto/character/image/video/comic；present_character |
| **Async** | fal/higress image/video adapters |
| **不泛化** | main-app、Yoda、legacy-metrics |

---

## 示例 B：服装商家 AI 做图

### 全栈映射

| 层 | 内容 |
|----|------|
| **UI** | 聊天区 +  garment 上传 + 任务面板 + before/after 对比 |
| **Application** | fashion-api, task-state, garment-api |
| **API** | /agent, /garments, /projects, /fashion-generation |
| **Agent mode** | auto, try_on, recolor |
| **Client tools** | present_result, pick_color |
| **Async** | fal-try-on, fal-recolor adapters |

### Task types

| type | 必填 input |
|------|-----------|
| try_on | garmentResourceId |
| recolor | garmentResourceId, targetColor |

### 并行时间线

```
A: 用户发话 → Agent SSE →「正在生成」→ completed（秒级）
B: create_task → workflow → resource → 任务面板更新（分钟级）
```

---

## 示例 C：纯 Workflow 工具（弱 Agent）

| 保留 | 省略 |
|------|------|
| generation task + adapter | Agent 层 |
| resource 上传 | 聊天 UI |
| 快捷按钮 UI | SSE |

架构：`routes` → `application` → `isomorphic/fashion-generation` → adapter。

---

## 示例 D：从 Popia 剪枝新全栈项目

### 直接搬

- TanStack Start + Hono + Drizzle 骨架
- domain/ 协议文件
- server/services/agent/*（runtime 全家桶）
- application/conversation/*（SSE 消费）
- components/ai-elements/*（prompt-input, tool）
- hono-client、stream-registry、isomorphic 模式

### 替换

- routes/ 页面与 -components
- isomorphic/* 业务
- agent/AGENTS.md + skills
- generation adapters

### 删除

- Popia 专有 routes（characters 编辑器、main-app、yoda）

---

## 新项目启动话术

```
按 fullstack-ai-app-architecture skill 搭建：

技术栈：TanStack Start + Hono + Drizzle + shadcn + Paraglide
业务：{描述}
Agent：{是否需要，哪些 mode}
异步 AI：{workflow 提供商}
页面：{列表页 + 聊天 + 任务面板等}

Phase 0 先搭 auth + layout + 1 个 CRUD
Phase 3 再接 Agent + SSE 聊天
Phase 4 再接 generation adapter
```

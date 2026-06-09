---
name: fullstack-ai-app-architecture
description: >-
  设计并实现生产级 AI 全栈应用（UI + 后端 + Agent）的可复用架构。涵盖 TanStack Start 同构全栈、
  Hono API、Clean Architecture 分层、TanStack Router/Query、Zustand 状态、Paraglide i18n、
  shadcn UI 约定、Drizzle+Postgres、typed Hono client、资源上传、异步生成 adapter，
  以及 Agent SSE/Run/工具/RPC 子系统。源自 Popia Creator。当用户新建 AI 应用、全栈 Agent 产品、
  对话式创作工具、SSE 流式 UI、同 repo 前后端、或询问 AI 应用技术架构如何复用时使用。
---

# 全栈 AI 应用架构（UI + 后端 + Agent）

> **总原则**：Domain 定契约；Service 执行业务；Route 做薄适配；Application 编排前端用例；Agent 是 Service 层的一个消费者（不是独立系统）。

参考实现：**Popia Creator** — TanStack Start + Hono + Drizzle + pi-coding-agent + React 19。

## 文档地图

| 读什么 | 何时 |
|--------|------|
| 本文 §1–§8 | 定整体架构、技术选型、分层职责 |
| [ui-patterns.md](ui-patterns.md) | 路由、组件、状态、i18n、流式 UI |
| [agent-patterns.md](agent-patterns.md) | Agent 协议、Run、工具、RPC、Snapshot |
| [reference.md](reference.md) | DB 表、API 清单、目录树、模板代码 |
| [examples.md](examples.md) | Popia / 服装商家等业务映射 |

---

## 1. 全栈拓扑

```
Browser / WebView
    │
    ▼
TanStack Router (src/routes/)          ← SSR/CSR 页面
    │ fetch / SSE
    ▼
routes/api.$.tsx → honoApp.fetch()     ← 同 repo API 入口，非独立后端
    │
    ▼
Hono Routes (server/hono/routes/)      ← 鉴权 + Zod 校验 + 调 service
    │
    ▼
Server Services (server/services/)     ← 业务 + DB + 外部 adapter
    ├── isomorphic/                    ← HTTP 与 Agent RPC 共用
    ├── agent/                         ← LLM 运行时（Framework Adapter）
    └── resources/ / auth/ / ...
    │
    ▼
PostgreSQL (Drizzle) + OSS/S3 + 第三方 API/workflow
```

**关键特征**：前后端同 repo、同类型（Domain 前后共用）、生产部署 Nitro（`node .output/server/index.mjs`）。

---

## 2. 五层 Clean Architecture

```
┌─────────────────────────────────────────────────────────┐
│ routes/              页面 UI + 路由局部组件 (-components) │
├─────────────────────────────────────────────────────────┤
│ application/         前端用例：API 封装、Zustand、SSE 消费 │
├─────────────────────────────────────────────────────────┤
│ domain/              Zod schema + 类型 + 纯函数（零 IO）   │
├─────────────────────────────────────────────────────────┤
│ server/hono/routes/  HTTP 薄层                           │
├─────────────────────────────────────────────────────────┤
│ server/services/     业务逻辑、DB、adapter、Agent runtime  │
└─────────────────────────────────────────────────────────┘
```

| 层 | 做什么 | 不做什么 |
|----|--------|----------|
| **routes/** | 渲染、布局、页面交互 | 不直接调 DB；不写 fetch 细节（走 application） |
| **application/** | hono client、TanStack Query、Zustand、SSE 解析 | 不定义 HTTP 路由 |
| **domain/** | 契约、校验 schema | 不访问网络/DB/DOM |
| **hono/routes/** | auth、validate、call service、SSE | 不写复杂业务 |
| **services/** | 业务、持久化、adapter | 不处理 HTTP cookie 细节（交给 auth middleware） |

**依赖方向**：routes → application → domain ← services。**Domain 是最内层稳定核心**。

---

## 3. 技术栈默认值

| 类别 | 选型 | 备注 |
|------|------|------|
| 全栈框架 | TanStack Start | SSR + 同构 |
| 构建/部署 | Vite + Nitro | Docker 可选 |
| 路由 | TanStack Router | 文件式，`/path/{route}.tsx` |
| 服务端状态 | TanStack Query | SSR 集成 `router-ssr-query` |
| 客户端跨组件状态 | Zustand | 会话态、UI 态、流式 draft |
| API | Hono | 挂 `/api/*`，OpenAPI + Scalar docs |
| API Client | `hono/client` | 类型安全，从 Router 类型推导 |
| DB | PostgreSQL + Drizzle | schema 真源 `db/schema.ts` |
| 校验 | Zod | 请求/响应 + domain |
| UI | shadcn + Tailwind v4 | 缺组件用 `pnpm dlx shadcn@latest add` |
| i18n | Paraglide | `messages/*.json`，禁改 `src/paraglide` |
| React | 19 + React Compiler | **不写** memo/useMemo/useCallback |
| Agent | pi-coding-agent（可换） | 仅 `server/services/agent/runtime.ts` 耦合 |
| 格式化 | oxfmt | 非 Prettier |

---

## 4. 后端模式

### 4.1 Hono 挂载

```typescript
// routes/api.$.tsx
ANY: ({ request }) => honoApp.fetch(request)

// server/hono/hono.ts
honoApp.route('/api', apiRouter)
  .route('/agent', agentApp)
  .route('/resources', resourcesApp)
  // ...
```

每个业务域一个 `routes/{name}.ts` sub-app；route 内：`requireAuth()` → `zValidator` → service。

### 4.2 Isomorphic Service（HTTP + Agent 共用）

```
isomorphic/{name}/
  contracts.ts    # Zod input/output（单一真源）
  service.ts      # 默认实现
  pg-*-service.ts # 可选 DB 实现
```

- HTTP route 和 Agent `run_code` RPC **同一 schema parse**
- 外部 SDK 细节藏在 **adapter** 里（fal、OSS、workflow）

### 4.3 异步生成任务

慢 AI 任务（做图、视频）：

```
create_task → adapter.submit → 第三方 workflow
     ↓ poll/webhook
succeeded → 写 resource → 通知 UI（非 Agent SSE）
```

Agent **只 create_task**；任务状态由 **generation API + 前端任务面板** 同步。

### 4.4 资源与上传

- 预签名上传 OSS/S3 → `resources` 表登记
- 消息附件、生成结果统一走 **resource** 模型 + `purpose` 枚举
- Agent 上下文加载图片：message → resource → OSS URL → ImageContent

### 4.5 鉴权

- JWT session（`server/services/auth/`）
- Hono middleware：`requireAuth()`、`getAuthUser(c)`
- 布局路由 `beforeLoad` 解析 session，未登录 redirect

---

## 5. 前端模式

详见 [ui-patterns.md](ui-patterns.md)。要点：

### 5.1 路由约定

- 页面：`src/routes/_app-layout/foo/route.tsx` 或 `foo.tsx`
- 页面私有组件：同目录 `-components/`（kebab-case）
- 路径名用文件路径，不用 `createFileRoute` 的 name 当 URL
- 大路由文件 >600 行 → 拆到 `-components`

### 5.2 Application 层

```
application/{feature}/
  {feature}-api.ts      # hono client 封装
  {feature}-state.ts    # Zustand store（如需跨组件）
```

- **服务端数据** → TanStack Query（列表、详情）
- **会话/UI 态** → Zustand（auth、conversation streaming、editor panel）
- **禁止 prop drilling** 跨多层；用 store 或 route context

### 5.3 Typed Client

```typescript
// hono-client.ts
export const honoClient = hc<HonoRouter>(origin + '/api', { fetch })
export const honoAgentClient = hc<AgentRouter>(origin + '/api/agent', { fetch })
```

Application 层通过 client 调用，不散落 raw `fetch('/api/...')`。

### 5.4 流式对话 UI

- SSE 解析在 `application/conversation/`
- 事件类型只认 **AgentEvent**（见 agent-patterns.md）
- `text_delta` → streaming assistant message
- `tool_call` / `tool_result` → 工具块渲染
- `completed` → reload DB 正式消息
- localStorage 存 `afterEventId` 支持 **断线续传**

### 5.5 组件分层

```
components/ui/           shadcn 基础
components/ai-elements/  对话、prompt-input、tool 展示
components/chat/         业务聊天组件
routes/.../-components/  页面专属
```

用 `renderXxx()` 拆 JSX；Growing route → 提取 `-components`。

---

## 6. Agent 子系统（概要）

Agent 不是第四条栈，而是 **services 层 + 独立 SSE 协议** 的组合。

| 概念 | 一句话 |
|------|--------|
| AgentEvent | 框架事件 → 产品 SSE 协议 |
| Run | 一轮执行的生命周期实体 |
| 三路工具 | 内置 / run_code RPC / client tool |
| Snapshot | 模型 session 持久化，与产品 messages 双轨 |
| Mode + Capability | 行为开关（focus prompt + RPC 白名单） |

完整细节 → [agent-patterns.md](agent-patterns.md)。

---

## 7. 两条 LLM 路径（全栈视角）

| 路径 | 走 Agent loop？ | 前端 | 后端 |
|------|----------------|------|------|
| 对话 + 工具 + 多步 | ✅ | SSE 流式聊天 | agent runtime |
| 灵感/分类/单次生成 | ❌ | 普通 POST + loading | `generateText` 独立 endpoint |

**不要**把所有 LLM 调用塞进 Agent。

---

## 8. 新项目脚手架 Checklist

```
Phase 0 — 仓库骨架
- [ ] TanStack Start + Hono + Drizzle + Tailwind + shadcn
- [ ] routes/api.$.tsx + honoApp
- [ ] hono-client typed client
- [ ] auth + _app-layout 鉴权壳
- [ ] Paraglide i18n

Phase 1 — Domain + DB
- [ ] domain/ 核心 schema
- [ ] db/schema.ts + db:push
- [ ] 至少 1 个 isomorphic service

Phase 2 — 业务 API + UI
- [ ] hono route + application api + 一个 CRUD 页面
- [ ] resource 上传（如需要）

Phase 3 — Agent
- [ ] agent runtime + SSE 四端点
- [ ] conversation UI（prompt-input + message list）
- [ ] run_code RPC 注册 + AGENTS.md

Phase 4 — 异步 AI（可选）
- [ ] generation task + adapter
- [ ] 任务列表 UI（与 Agent SSE 并行时间线）

Phase 5 — 部署
- [ ] vite build + Nitro start / Docker
- [ ] env 文档（DATABASE_URL、LLM key、OSS）
```

---

## 9. 并行时间线（做图类 App 必懂）

用户发一句话后，**两条时间线同时进行**：

```
时间线 A（秒级）: 用户消息 → Agent SSE → 文字回复 + create_task → completed
时间线 B（分钟级）: task queued → workflow → resource → UI 任务面板更新
```

前端需同时处理：**聊天流** + **任务状态**（Query 轮询或 WebSocket），不能只在 SSE 里等出图。

---

## 10. 反模式

| 反模式 | 正确做法 |
|--------|----------|
| 页面里直接 SQL / 调 adapter | 走 service |
| 前端 parse 框架原生 LLM 事件 | 只认 AgentEvent |
| 每个页面散落 fetch | application/*-api.ts + hono client |
| Agent 轮询慢任务阻塞 SSE | 任务 service + 独立 UI |
|  giant React 组件 | -components + renderXxx |
| 手写 memo | 依赖 React Compiler |
| 编辑 src/paraglide | 改 messages/*.json |

---

## 11. 框架/业务替换指南

| 换什么 | 改哪里 |
|--------|--------|
| LLM Agent 框架 | `server/services/agent/runtime.ts` |
| 部署目标 | vite/nitro 配置 |
| UI 框架 | routes/ + components/（domain/services 可保留） |
| 业务实体 | domain + isomorphic + routes |
| 第三方 workflow | generation adapters |

---

## 附加资源

- UI 路由、状态、i18n、流式组件：[ui-patterns.md](ui-patterns.md)
- Agent 协议、Run、工具、RPC：[agent-patterns.md](agent-patterns.md)
- Schema、目录树、API 模板：[reference.md](reference.md)
- 业务映射示例：[examples.md](examples.md)

# Agent 子系统模式

> Agent 是 `server/services` 的一层，通过 **AgentEvent SSE** 与前端通信；业务仍走 **isomorphic service**。

## AgentEvent 协议

```typescript
type AgentEvent =
  | { type: 'user_message_created'; conversationId: string; messageId: string }
  | { type: 'thinking_delta'; delta: string }
  | { type: 'text_delta'; delta: string }
  | { type: 'tool_call'; toolCallId: string; toolName: string; arguments: JsonObject }
  | { type: 'tool_result'; toolCallId: string; toolName: string; parts: ContentPart[]; isError?: boolean }
  | { type: 'client_tool_input_required'; runId: string; messageId: string; toolCallId: string; toolName: string }
  | { type: 'completed'; runId: string; messageId: string }
  | { type: 'failed'; runId?: string; error: string }
```

**映射**：`FrameworkEvent → extractAgentEvents() → AgentEvent → SSE → 前端`

前端 **禁止** 直接 parse pi/LangChain/LangGraph 原生事件。

---

## Run 生命周期

```
queued → running → completed | failed | cancelled
```

- 每轮 `sendMessage` / `sendClientToolResult` 创建新 run
- 字段：`triggerMessageId`、`providerRunId`（关联模型 trace）
- **同一 conversation 禁止并行 run**
- Turn timeout + stale run 清理
- 失败：`persistFailedRunTrace` 保留 partial 消息

---

## 三路工具

| 类型 | 示例 | 执行 |
|------|------|------|
| 内置 | read, grep, find, ls | Agent 框架 |
| 服务端 | `run_code` | 沙箱 JS → `rpc(service, fn, args)` |
| 客户端 | `present_*`, `pick_*` | 前端渲染 / 用户输入 |

### 硬边界

1. Client tool **不能**从 run_code 模拟或 handoff
2. run_code **无通用网络**；仅 RPC 白名单
3. Client tool：
   - `result: none` — 展示型（如 present_result）
   - `result: user_input` — 暂停 → `client-tool-results:send` 续跑

---

## Isomorphic RPC

```
isomorphic/{name}/contracts.ts   ← Zod schema 单一真源
isomorphic/{name}/service.ts
code-mode/internal-rpc.ts        ← 注册表
code-mode/run-code.ts            ← 沙箱执行
```

```typescript
// run_code 内
await rpc('media_generation', 'create_task', { type: '...', input: {...} })
```

Capability prompt 从 contracts **自动生成**，写入 run_code 工具描述。

---

## 双轨消息 + Snapshot

| 存储 | 内容 |
|------|------|
| `messages` | 产品消息（UI 展示） |
| `conversation_state_snapshots` | 框架 session + compaction 摘要 |

加载逻辑：

```
snapshot.piMessages + messages where seqNum > snapshot.cutoff → restoreSession
```

Snapshot 存 session 时 **strip 图片二进制**；prompt 前按需从 OSS 加载。

---

## HTTP API（Agent 专用）

```
POST /api/agent/conversations
GET  /api/agent/conversations/:id
POST /api/agent/conversations/:id/messages:send              → SSE
GET  /api/agent/conversations/:id/messages:resume           → SSE
POST /api/agent/conversations/:id/client-tool-results:send  → SSE
```

### Stream Registry

- 内存缓冲最近 ~2000 事件
- `afterEventId` 重放
- `completed`/`failed` 后 terminal，保留数分钟

---

## 一轮对话流程

```
sendMessage
  → appendUserMessages (DB)
  → createConversationRun
  → loadAgentContext
  → inject AGENTS.md + skills + mode focus + capability
  → createAgentSession → prompt()
  → subscribe → AgentEvent + 增量 DB
  → tool loop (framework)
  → saveAgentSnapshot → completeRun → SSE completed
```

### 增量持久化

| Framework 事件 | DB 动作 |
|----------------|---------|
| message_end (assistant) | appendMessage assistant |
| tool_execution_end | appendMessage tool |

---

## Mode + Capability

| 层 | 控制 |
|----|------|
| **Mode** | focus prompt（任务类型行为） |
| **Capability** | run_code RPC 白名单 |

Mode 存在 `conversation.metadata`；Capability 可 per-conversation 配置。

---

## AGENTS.md + Skills

```
agent/
├── AGENTS.md           # persona、工具边界、业务规则（运行时加载）
└── skills/{name}/
    └── SKILL.md        # 创作/工作流指南
```

ResourceLoader 加载 AGENTS.md + skill paths；**compaction 开启** 防 context 爆。

### AGENTS.md 必写章节

- 基本原则（语言、不暴露内部 id）
- 工具边界（run_code vs client tool）
- 异步任务规则（create 不 poll）
- 业务分流表

---

## 异步生成（与 Agent 协作）

```
Agent --run_code--> create_task --> adapter --> workflow
                                              ↓
                                    task service 更新
                                              ↓
                              前端 Query 轮询 / 通知（非 SSE）
```

Agent 面向用户：**「图片正在生成」**，不说 task id。

---

## 独立 LLM 任务

灵感、分类、打标 → `generateText` + 独立 Hono route，**不进 Agent loop**。

---

## Framework Adapter 接口

换 Agent 框架只改此层：

```typescript
interface AgentRuntimeAdapter {
  runTurn(input: {
    userId: string
    conversationId: string
    triggerMessageId: string
    onEvent: (event: AgentEvent) => void | Promise<void>
  }): Promise<{ runId: string; messageId: string }>
}
```

---

## Agent 反模式

- tool 内直接 SQL
- Agent poll 慢任务
- client tool handoff via run_code
- 所有 LLM 进 Agent
- 框架事件泄漏到前端

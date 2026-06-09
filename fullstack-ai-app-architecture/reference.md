# 全栈参考手册

## 完整目录树

```
project/
├── agent/                          # Agent persona（非 TS 代码）
│   ├── AGENTS.md
│   └── skills/
├── messages/                       # Paraglide 源翻译
├── src/
│   ├── domain/                     # 契约层
│   ├── application/                # 前端用例层
│   ├── routes/                     # TanStack Router 页面
│   │   ├── api.$.tsx
│   │   └── _app-layout/
│   ├── components/
│   │   ├── ui/
│   │   ├── ai-elements/
│   │   └── layout/
│   ├── store/                      # 全局 UI store（可选）
│   ├── lib/                        # 工具、constants、yoda 等
│   ├── integrations/               # TanStack Query provider 等
│   ├── db/
│   │   ├── schema.ts               # ★ schema 真源
│   │   └── index.ts
│   ├── server/
│   │   ├── env.ts
│   │   ├── hono/
│   │   │   ├── hono.ts
│   │   │   └── routes/*.ts
│   │   └── services/
│   │       ├── agent/
│   │       ├── auth/
│   │       ├── isomorphic/
│   │       └── resources/
│   ├── hono-client.ts
│   ├── router.tsx
│   └── client.tsx
├── drizzle/                        # 生成 migration（勿手改）
├── vite.config.ts
├── docker-compose.yml
└── package.json
```

Import alias：`#/*` → `./src/*`

---

## 环境变量（典型）

```bash
DATABASE_URL=
JWT_SECRET_KEY=
# LLM
YUANSHI_HIGRESS_KEY=
YUANSHI_LLM_BASE_URL=
# OSS
OSS_ACCESS_KEY_ID=
OSS_BUCKET=
# Agent
AGENT_TURN_TIMEOUT_SECONDS=360
# App
PORT=4000
```

---

## Hono 路由清单模板

| 前缀 | 职责 |
|------|------|
| `/api/health` | 健康检查 |
| `/api/auth` | 登录、session |
| `/api/agent` | 对话 SSE |
| `/api/resources` | 上传、资源库 |
| `/api/generation` | 异步任务 CRUD/查询 |
| `/api/{business}` | 业务 CRUD |
| `/api/docs` | OpenAPI Scalar |
| `/api/_agent` | run_code 内部 RPC（非公开） |

Route 模板：

```typescript
export const fooApp = new Hono<{ Variables: AuthVariables }>()
  .use('*', requireAuth())
  .get('/', zValidator('query', listSchema), async (c) => {
    const user = getAuthUser(c)
    const data = await fooService.list({ ...c.req.valid('query'), userId: user.id })
    return c.json(listResponseSchema.parse(data))
  })
```

---

## DB 表

### 用户与鉴权

```typescript
// users 或通过外部 id 映射；session 用 JWT cookie
```

### conversations / messages / runs / snapshots

见 [agent-patterns.md](agent-patterns.md) 双轨消息。

### resources

```typescript
{
  id: uuid
  userId: number
  type: 'image' | 'video' | 'audio' | 'file'
  purpose: string          // cover_image | garment | result | ...
  storageKey: string
  url?: string
  metadata: JsonObject
}
```

### generation_tasks

```typescript
{
  id: uuid
  userId: number
  type: string              // try_on | image_generation | ...
  status: 'queued' | 'running' | 'succeeded' | 'failed' | 'cancelled'
  input: JsonObject
  output?: JsonObject
  adapter: string
  adapterTaskId?: string
  resultResourceId?: uuid
  errorMessage?: string
}
```

---

## Generation Adapter

```typescript
type GenerationAdapter = {
  id: string
  submit: (input: SubmitInput) => Promise<{ adapterTaskId: string; status: 'queued' }>
  getResult: (input: { adapterTaskId: string }) => Promise<{
    status: 'running' | 'succeeded' | 'failed'
    output?: JsonObject
    errorMessage?: string
  }>
}
```

Task service：DB → adapter → webhook/poll → resource 入库。

---

## Isomorphic Service 模板

```typescript
// contracts.ts
export const createItemInputSchema = z.object({
  shopId: z.uuid(),
  name: z.string().min(1),
}).strict()

// service.ts
export const demoService = {
  async createItem(input: CreateItemInput, ctx: ServiceContext) {
    const parsed = createItemInputSchema.parse(input)
    // ...
  },
}

// hono route 与 RPC 共用 createItemInputSchema.parse
```

---

## RPC 注册

```typescript
registerRpc('demo', {
  createItem: { schema: createItemInputSchema, handler: (input, ctx) => demoService.createItem(input, ctx) },
})
```

---

## 资源上传流

```
1. POST /resources/upload-url → presigned POST/PUT
2. 客户端直传 OSS
3. POST /resources → 登记 resource 记录
4. message metadata.attachments 引用 resourceId
5. Agent loadAgentContext 时 resolve 为 ImageContent
```

---

## TanStack Router 配置要点

```typescript
createTanStackRouter({
  routeTree,
  context: { queryClient },
  defaultPendingMs: 400,      // 骨架屏延迟
  defaultPendingMinMs: 800,   // 骨架屏最短展示
})
setupRouterSsrQueryIntegration({ router, queryClient })
```

---

## 部署

```bash
pnpm build          # vite build → .output/
pnpm start          # node .output/server/index.mjs
# 或 docker-compose up
```

Nitro 配置在 `vite.config.ts`；Node 版本 pin 在 `package.json engines`。

---

## 脚本命令模板

```json
{
  "dev": "vite dev --host --port 3000",
  "build": "vite build",
  "start": "node .output/server/index.mjs",
  "db:push": "drizzle-kit push",
  "test": "vitest run",
  "fmt": "oxfmt"
}
```

---

## OpenAPI

Hono + hono-openapi + Scalar `@ /api/docs`。新增 route 时加 `describeRoute` + Zod resolver。

---

## 工作量参考（全栈 MVP）

| 模块 | 人天 |
|------|------|
| 脚手架 + auth + layout | 2–3 |
| Domain + DB + 1 业务 API | 2–3 |
| 1 业务页面 + Query | 2–3 |
| Resource 上传 | 1–2 |
| Agent runtime + SSE + 聊天 UI | 5–7 |
| 1 generation adapter + 任务 UI | 3–5 |
| **合计** | **~15–23** |

Agent 细节见 [agent-patterns.md](agent-patterns.md)。

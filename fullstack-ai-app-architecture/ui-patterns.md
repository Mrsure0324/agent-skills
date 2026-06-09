# UI 层模式

## 路由结构

```
src/routes/
├── __root.tsx
├── login.tsx
├── api.$.tsx                    # API Catch-all → Hono
├── _app-layout/                 # 需登录的主壳
│   ├── route.tsx                # beforeLoad 鉴权 + AppShell
│   ├── index.tsx                # 首页
│   ├── conversation/
│   │   ├── $conversationId.tsx
│   │   └── -components/         # 页面私有组件
│   └── {feature}/
│       ├── route.tsx
│       └── -components/
└── [_]dev/                      # 开发调试页（可选）
```

### 路由规则

- 用 **`/path/to/{route}.tsx`**，方便同目录放 `-components`、`-utils`
- 布局路由：`createFileRoute('/_app-layout')` + `<Outlet />`
- `beforeLoad`：鉴权、redirect、预加载 session
- `pendingComponent`：骨架屏；配合 `defaultPendingMs` 防闪烁
- 动态参数：`$id.tsx` 或 `$id/route.tsx`

### 鉴权布局模板

```typescript
export const Route = createFileRoute('/_app-layout')({
  beforeLoad: async ({ location }) => {
    const session = await resolveRouteAuthSession()
    if (!session) throw redirect({ to: '/login', search: { redirect: location.href } })
    return { session }
  },
  component: () => (
    <AppShell session={Route.useRouteContext().session}>
      <Outlet />
    </AppShell>
  ),
})
```

---

## Application 层职责

| 文件类型 | 职责 | 示例 |
|----------|------|------|
| `*-api.ts` | hono client 调用、SSE 读取、错误解析 | `conversation-api.ts` |
| `*-state.ts` | Zustand：跨组件会话态 | `conversation-state.ts`, `auth-state.ts` |
| `*-store.ts` | 功能型 store（上传流、编辑器面板） | `image-upload-flow-store.ts` |
| 纯函数 | 分组、格式化、metadata 解析 | `group-conversations-by-day.ts` |

### API 封装模式

```typescript
// application/foo/foo-api.ts
import { honoClient } from '#/hono-client.ts'
import { fooResponseSchema } from '#/domain/foo.ts'

export async function listFoo() {
  const res = await honoClient.foo.$get()
  if (!res.ok) throw await parseApiError(res)
  return fooResponseSchema.parse(await res.json())
}
```

### SSE 消费模式

```typescript
for await (const { id, event } of readSse(response.body)) {
  if (id !== undefined) saveResumeCursor(conversationId, id)
  switch (event.type) {
    case 'text_delta': appendStreamingText(event.delta); break
    case 'completed': await reloadFromDb(); break
    case 'failed': throw new Error(event.error)
  }
}
```

---

## 状态管理决策树

```
数据来自服务端、需缓存/重试？
  ├─ 是 → TanStack Query（list/detail/mutation）
  └─ 否 → 是否跨多个 distant 组件？
           ├─ 是 → Zustand store
           └─ 否 → useState / route context
```

### Zustand 适用场景

- 当前登录 session（`auth-state`）
- 对话列表 + 流式 streaming draft（`conversation-state`）
- 编辑器面板开闭、上传进度
- 全局 UI（sidebar collapse → `ui-store`）

### TanStack Query 适用场景

- 对话详情、角色列表、资源库
- 生成任务列表（轮询 `refetchInterval`）
- SSR prefetch + hydration

---

## 组件约定

### 目录

```
components/ui/              # shadcn（Button, Sheet, ...）
components/ai-elements/       # 可复用 AI UI（prompt-input, tool, conversation）
components/chat/              # 业务聊天
components/layout/            # AppShell, nav, background
components/icons/             # SVG 图标
routes/.../-components/      # 仅该路由使用
```

### React 风格

- **不写** `memo` / `useMemo` / `useCallback`（React Compiler 负责）
- 大 JSX 块 → `renderMessageList()` / `renderToolCall()` 函数
- 函数参数用 **named object**，不用位置参数
- 滚动区域：Tailwind `overflow-y-auto`，避免 `<ScrollArea />`

### 流式 UI 要点

- 流式 assistant 用固定 id（如 `streaming-assistant-message`）
- `completed` 后从 store 移除 streaming 占位，reload DB 消息
- `tool_call` 在流式 message 上追加 part；`tool_result` 单独 append 或更新
- Client tool 卡片：解析 `tool_call` name + arguments → 渲染交互 UI → 提交 `client-tool-results:send`

### Prompt Input

- 附件、mode 切换、character 选择作为 metadata 随 message 发送
- `displayText` 与真实 prompt 分离（UI 展示 vs 模型输入）

---

## i18n（Paraglide）

```
messages/en.json, messages/zh.json   # 源文件（可增语言）
src/paraglide/                         # 生成，禁止手改
```

```typescript
import * as m from '@/paraglide/messages.js'
m.home_page()
m.greeting({ name: user.name })
```

- 用户可见文案 **必须** 走 Paraglide
- key 稳定；动态值用 typed parameters，不拼接字符串

---

## 样式与 UI 库

- Tailwind v4 + `@tailwindcss/vite`
- shadcn：缺组件 `pnpm dlx shadcn@latest add {component}`
- `cn()` 合并 class（`lib/utils.ts`）
- 响应式：desktop/mobile 分支可用 `use-is-desktop`；移动端 tab bar + 独立 header

---

## Hono Client 类型安全

```typescript
import { hc } from 'hono/client'
import type { HonoRouter } from '@/server/hono/hono'

export const honoClient = hc<HonoRouter>(origin + '/api', { fetch })

// 子 router 可单独 typed client
export const honoAgentClient = hc<AgentRouter>(origin + '/api/agent', { fetch })
```

- Router 类型从 `typeof apiRouter` export
- SSR 时 fetch 需传 request context 的 fetch 实现

---

## 页面 + Agent + 任务 三栏布局（做图类 App）

```
┌──────────┬─────────────────────┬──────────────┐
│ 侧边栏    │  主区（聊天 / 编辑器）  │ 任务/属性面板  │
│ 项目/历史 │  prompt + messages  │ 生成队列      │
└──────────┴─────────────────────┴──────────────┘
```

- 主区：Agent SSE 对话
- 右栏：TanStack Query 轮询 `generation tasks`
- 点击任务结果 → 插入 conversation 或打开 resource 详情

---

## 前端测试

- 组件测试：`vitest` + `@testing-library/react`
- domain / application 纯函数：优先单测
- SSE：mock `ReadableStream` 测 `readSse` 解析

---

## 新页面 Checklist

```
- [ ] routes/_app-layout/{feature}/route.tsx
- [ ] -components/ 拆分（超 200 行考虑提取）
- [ ] application/{feature}/{feature}-api.ts
- [ ] domain/{feature}.ts schema
- [ ] messages/en.json + zh.json 文案
- [ ] 数据用 Query 或 Zustand（按决策树）
- [ ] 移动端布局是否需单独 header/tab
```

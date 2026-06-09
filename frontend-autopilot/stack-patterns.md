# Stack Patterns

Per-framework code organization patterns. The agent reads this file to generate code matching the project's tech stack conventions.

---

## React (Vite / CRA)

### Page Component

```tsx
import { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getOrderList, deleteOrder } from '@/api/order';
import type { OrderListParams, OrderItem } from '@/types/order';

export default function OrderListPage() {
  const [params, setParams] = useState<OrderListParams>({ page: 1, pageSize: 20 });
  const queryClient = useQueryClient();

  const { data, isLoading, error } = useQuery({
    queryKey: ['orders', params],
    queryFn: () => getOrderList(params),
  });

  const deleteMutation = useMutation({
    mutationFn: deleteOrder,
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['orders'] }),
  });

  if (isLoading) return <PageSkeleton />;
  if (error) return <ErrorState onRetry={() => queryClient.invalidateQueries({ queryKey: ['orders'] })} />;
  if (!data?.list.length) return <EmptyState />;

  return (/* JSX */);
}
```

### Directory Convention

```
src/
├── api/           # Request functions: one file per module
│   └── order.ts   # getOrderList, getOrderDetail, createOrder, ...
├── components/    # Shared components
├── hooks/         # Custom hooks: useXxx
├── pages/         # Page components: one dir per page
│   └── order/
│       ├── index.tsx
│       ├── components/   # Page-specific components
│       └── hooks/        # Page-specific hooks
├── types/         # TypeScript types: one file per module
│   └── order.ts
└── utils/
```

---

## Next.js (App Router)

### Page Component

```tsx
// app/orders/page.tsx
import { Suspense } from 'react';
import OrderList from './components/OrderList';
import OrderListSkeleton from './components/OrderListSkeleton';

export default function OrdersPage() {
  return (
    <Suspense fallback={<OrderListSkeleton />}>
      <OrderList />
    </Suspense>
  );
}
```

### Server Action

```tsx
// app/orders/actions.ts
'use server';

import { revalidatePath } from 'next/cache';

export async function deleteOrder(id: string) {
  await fetch(`${process.env.API_URL}/api/orders/${id}`, { method: 'DELETE' });
  revalidatePath('/orders');
}
```

### Directory Convention

```
app/
├── orders/
│   ├── page.tsx           # Page entry
│   ├── loading.tsx        # Loading UI (auto Suspense boundary)
│   ├── error.tsx          # Error UI (auto ErrorBoundary)
│   ├── actions.ts         # Server actions
│   └── components/        # Page-specific components
├── api/                   # API routes (if needed)
lib/
├── api/                   # API client functions
└── types/
```

---

## Vue 3 (Composition API)

### Page Component

```vue
<script setup lang="ts">
import { ref, watch } from 'vue';
import { useQuery, useMutation, useQueryClient } from '@tanstack/vue-query';
import { getOrderList, deleteOrder } from '@/api/order';
import type { OrderListParams } from '@/types/order';

const params = ref<OrderListParams>({ page: 1, pageSize: 20 });
const queryClient = useQueryClient();

const { data, isLoading, error } = useQuery({
  queryKey: ['orders', params],
  queryFn: () => getOrderList(params.value),
});

const { mutate: doDelete } = useMutation({
  mutationFn: deleteOrder,
  onSuccess: () => queryClient.invalidateQueries({ queryKey: ['orders'] }),
});
</script>

<template>
  <PageSkeleton v-if="isLoading" />
  <ErrorState v-else-if="error" @retry="() => queryClient.invalidateQueries({ queryKey: ['orders'] })" />
  <EmptyState v-else-if="!data?.list.length" />
  <div v-else><!-- content --></div>
</template>
```

### Directory Convention

```
src/
├── api/             # Request functions
├── components/      # Global shared components
├── composables/     # Composables (Vue equivalent of hooks): useXxx
├── views/ or pages/ # Page components
│   └── order/
│       ├── index.vue
│       └── components/
├── stores/          # Pinia stores
│   └── order.ts
├── types/
└── utils/
```

---

## Nuxt 3

### Page Component

```vue
<!-- pages/orders/index.vue -->
<script setup lang="ts">
const params = ref({ page: 1, pageSize: 20 });

const { data, pending, error, refresh } = await useFetch('/api/orders', {
  query: params,
});
</script>

<template>
  <NuxtLayout>
    <div v-if="pending"><OrderSkeleton /></div>
    <div v-else-if="error"><ErrorState @retry="refresh" /></div>
    <div v-else><!-- content --></div>
  </NuxtLayout>
</template>
```

### Directory Convention

```
├── pages/            # File-based routing
│   └── orders/
│       ├── index.vue
│       └── [id].vue
├── components/       # Auto-imported components
├── composables/      # Auto-imported composables
├── server/
│   └── api/          # Server API routes
├── stores/
└── types/
```

---

## React Native / Expo

### Screen Component

```tsx
import { FlatList, RefreshControl } from 'react-native';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useRouter } from 'expo-router';
import { getOrderList } from '@/api/order';

export default function OrderListScreen() {
  const router = useRouter();
  const queryClient = useQueryClient();
  const [refreshing, setRefreshing] = useState(false);

  const { data, isLoading } = useQuery({
    queryKey: ['orders'],
    queryFn: getOrderList,
  });

  const onRefresh = async () => {
    setRefreshing(true);
    await queryClient.invalidateQueries({ queryKey: ['orders'] });
    setRefreshing(false);
  };

  return (
    <FlatList
      data={data?.list}
      renderItem={({ item }) => (
        <OrderCard item={item} onPress={() => router.push(`/orders/${item.id}`)} />
      )}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} />}
      ListEmptyComponent={isLoading ? <SkeletonList /> : <EmptyState />}
    />
  );
}
```

### Directory Convention (Expo Router)

```
app/
├── (tabs)/
│   ├── _layout.tsx
│   ├── index.tsx
│   └── orders/
│       ├── index.tsx
│       └── [id].tsx
components/
├── ui/               # Reusable UI primitives
└── order/            # Feature-specific components
api/
hooks/
types/
```

---

## Taro (WeChat Mini Program)

### Page Component

```tsx
import { View } from '@tarojs/components';
import { useDidShow, useReachBottom } from '@tarojs/taro';
import { useState, useEffect } from 'react';
import { getOrderList } from '@/api/order';

export default function OrderList() {
  const [list, setList] = useState([]);
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(false);

  const fetchData = async (p: number) => {
    setLoading(true);
    const res = await getOrderList({ page: p, pageSize: 20 });
    setList(prev => p === 1 ? res.data.list : [...prev, ...res.data.list]);
    setLoading(false);
  };

  useDidShow(() => fetchData(1));

  useReachBottom(() => {
    setPage(p => p + 1);
    fetchData(page + 1);
  });

  return <View>{/* content */}</View>;
}
```

### Directory Convention

```
src/
├── pages/
│   └── order/
│       ├── list/
│       │   ├── index.tsx
│       │   └── index.config.ts   # Page config (title, etc.)
│       └── detail/
├── components/
├── api/
├── types/
└── utils/
```

---

## uni-app (Vue 3)

### Page Component

```vue
<script setup lang="ts">
import { ref, onMounted } from 'vue';
import { onReachBottom, onPullDownRefresh } from '@dcloudio/uni-app';
import { getOrderList } from '@/api/order';

const list = ref([]);
const page = ref(1);

const fetchData = async (p: number) => {
  const res = await getOrderList({ page: p });
  list.value = p === 1 ? res.data.list : [...list.value, ...res.data.list];
};

onMounted(() => fetchData(1));
onPullDownRefresh(async () => {
  page.value = 1;
  await fetchData(1);
  uni.stopPullDownRefresh();
});
onReachBottom(() => {
  page.value++;
  fetchData(page.value);
});
</script>

<template>
  <view><!-- content --></view>
</template>
```

### Directory Convention

```
src/
├── pages/
│   └── order/
│       ├── list.vue
│       └── detail.vue
├── components/
├── api/
├── stores/           # Pinia
├── types/
└── pages.json        # Route config
```

---

## Common Patterns (All Frameworks)

### API Request Function

```typescript
// Axios-based
import request from '@/utils/request';
import type { OrderListParams, OrderListResponse, OrderDetail } from '@/types/order';

export const getOrderList = (params: OrderListParams) =>
  request.get<OrderListResponse>('/api/orders', { params });

export const getOrderDetail = (id: string) =>
  request.get<OrderDetail>(`/api/orders/${id}`);

export const createOrder = (data: CreateOrderParams) =>
  request.post<OrderDetail>('/api/orders', data);

export const deleteOrder = (id: string) =>
  request.delete(`/api/orders/${id}`);
```

### Type Definitions

```typescript
export interface OrderItem {
  id: string;
  orderNo: string;
  status: OrderStatus;
  amount: number;
  createdAt: string;
  updatedAt: string;
}

export enum OrderStatus {
  Pending = 'pending',
  Processing = 'processing',
  Completed = 'completed',
  Cancelled = 'cancelled',
}

export interface OrderListParams {
  page?: number;
  pageSize?: number;
  status?: OrderStatus;
  keyword?: string;
}

export interface OrderListResponse {
  list: OrderItem[];
  pagination: {
    page: number;
    pageSize: number;
    total: number;
  };
}
```

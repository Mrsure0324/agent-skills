# Templates

Reference templates for project documentation and configuration. The agent reads this file when scaffolding docs or when the user asks for template formats.

---

## API Document Template

Use this template when creating `docs/api/*.md` files.

```markdown
# [Module Name] API

## [Endpoint Name]

- **Method**: GET | POST | PUT | DELETE
- **URL**: `/api/v1/xxx`
- **Description**: Brief description of what this endpoint does

### Headers

| Header | Type | Required | Description |
|--------|------|----------|-------------|
| Authorization | string | Yes | Bearer token |

### Path Parameters

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| id | string | Yes | Resource ID |

### Query Parameters

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| page | number | No | 1 | Page number |
| pageSize | number | No | 20 | Items per page |
| keyword | string | No | - | Search keyword |

### Request Body

```json
{
  "name": "string, required, display name",
  "status": "enum(active|inactive), required",
  "tags": ["string array, optional"]
}
```

### Response

**Success (200)**:
```json
{
  "code": 0,
  "message": "success",
  "data": {
    "list": [
      {
        "id": "string",
        "name": "string",
        "status": "active",
        "createdAt": "2024-01-01T00:00:00Z",
        "updatedAt": "2024-01-01T00:00:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 100
    }
  }
}
```

**Error Responses**:

| Code | Message | Description |
|------|---------|-------------|
| 400 | Invalid parameters | Request validation failed |
| 401 | Unauthorized | Token missing or expired |
| 403 | Forbidden | No permission |
| 404 | Not found | Resource not found |
| 500 | Internal error | Server error |

### Mock Data

```json
{
  "code": 0,
  "data": {
    "list": [
      { "id": "1", "name": "Item 1", "status": "active" },
      { "id": "2", "name": "Item 2", "status": "inactive" }
    ],
    "pagination": { "page": 1, "pageSize": 20, "total": 2 }
  }
}
```
```

---

## Interaction Document Template

Use this template when creating `docs/interactions/*.md` files.

```markdown
# [Page/Feature Name] Interaction Spec

## Page States

| State | Condition | Display |
|-------|-----------|---------|
| Loading | Data is being fetched | Skeleton / Spinner |
| Empty | Data list is empty | Empty illustration + action button |
| Error | Request failed | Error message + retry button |
| Normal | Data loaded successfully | Content list |

## User Flows

### Flow 1: [Primary Action]

1. User opens the page
2. System fetches data from [API endpoint]
3. Display loading state during fetch
4. On success → render data list
5. On failure → show error state with retry

### Flow 2: [Search / Filter]

1. User types in search input
2. Debounce 300ms, then trigger search API
3. Show loading indicator on the list area (not full page)
4. Replace list content with search results
5. If no results → show "no matching results" state

### Flow 3: [Create / Edit]

1. User clicks "Create" / "Edit" button
2. Open modal / navigate to form page
3. User fills in form fields
4. Validate on blur: [list validation rules]
5. Submit → call API → show loading on submit button
6. On success → close modal + refresh list + show success toast
7. On failure → show error message, keep form open

## Click Actions

| Element | Action | Detail |
|---------|--------|--------|
| List row | Navigate | Go to `/detail/:id` |
| Edit button | Open modal | Pre-fill form with current data |
| Delete button | Confirm dialog | Show "Are you sure?" → call delete API |
| Search input | Filter list | Debounce 300ms → refetch with keyword |
| Pagination | Switch page | Refetch with new page number |
| Status tag | Filter | Filter list by clicked status |

## Form Validation Rules

| Field | Rules |
|-------|-------|
| name | Required, 2-50 chars |
| email | Required, valid email format |
| phone | Optional, valid phone number |

## Edge Cases

- Network timeout: show retry option after 10s
- Concurrent edits: show conflict resolution dialog
- Large data sets: implement virtual scrolling for 1000+ items
- Browser back: preserve filter/search state via URL params
```

---

## .autopilot.yml Configuration Reference

Full schema for the project-level configuration file.

```yaml
# .autopilot.yml
# Place in project root to customize the frontend-autopilot workflow.
# All fields are optional — omit any section to use auto-detection.

version: 1

# ─── Tech Stack ───────────────────────────────────────
# Override auto-detected technology choices.
stack:
  framework: next            # react | vue | nuxt | expo | taro | uniapp | flutter
  ui_lib: antd               # antd | element-plus | shadcn | vant | native-base | none
  state: zustand             # zustand | pinia | redux | mobx | vuex | none
  request: react-query       # axios | fetch | react-query | swr | umi-request
  style: tailwind            # tailwind | css-modules | styled-components | scss | less

# ─── Directory Structure ─────────────────────────────
# Override auto-detected directory paths (relative to project root).
structure:
  components: src/components
  pages: src/pages
  api: src/services
  types: src/types
  hooks: src/hooks

# ─── Phase Customization ─────────────────────────────
phases:

  # Phase 0: Init
  init:
    skip: false              # Set true to skip environment re-detection

  # Phase 1: Design Parsing
  design:
    instructions: |
      Extra instructions for design parsing phase.
      Example:
      - Use design tokens from @/styles/tokens.ts
      - Map Figma colors to CSS custom properties
    component_map:           # Explicit Figma component → project component mapping
      FigmaButton: "@/components/ui/Button"
      FigmaCard: "@/components/ui/Card"
      FigmaInput: "@/components/ui/Input"

  # Phase 2: API Integration
  api:
    instructions: |
      Extra instructions for API integration phase.
      Example:
      - All request functions must return { data, error } format
      - Use interceptors for auth token refresh
    openapi_spec: docs/openapi.yaml   # Path to OpenAPI/Swagger spec (skip manual docs)

  # Phase 3: Code Generation
  generate:
    instructions: |
      Extra instructions for code generation phase.
      Example:
      - Every page must include ErrorBoundary
      - Use Suspense for async components
      - All text must use i18n keys, no hardcoded strings
    pre_hooks:               # Executed before code generation
      - "Verify route is registered in router config"
      - "Check for naming conflicts with existing components"
    post_hooks:              # Executed after code generation
      - "Generate Storybook stories for new components"
      - "Extract Chinese text to i18n locale files"
      - "Run prettier on generated files"

  # Phase 4: Verification
  verify:
    dev_server: "http://localhost:3000"    # Dev server URL
    instructions: |
      Extra verification steps.
      Example:
      - Test dark mode toggle
      - Verify form validation messages
    extra_checks:
      - accessibility        # Check a11y (alt texts, aria labels)
      - responsive           # Test 375px, 768px, 1440px breakpoints

# ─── Custom Phases ────────────────────────────────────
# Additional phases executed after Phase 4, in order.
custom_phases:
  - name: i18n
    description: "Internationalization processing"
    instructions: |
      - Scan generated code for hardcoded Chinese/English text
      - Add keys to src/locales/zh-CN.json and src/locales/en-US.json
      - Replace hardcoded text with t('key') calls

  - name: storybook
    description: "Generate Storybook documentation"
    instructions: |
      - Create .stories.tsx for each new component
      - Include all prop variants
      - Add play functions for interactive stories

  - name: test
    description: "Generate unit tests"
    instructions: |
      - Create .test.tsx for each new component
      - Test rendering, user interactions, and API calls
      - Use MSW for API mocking
```

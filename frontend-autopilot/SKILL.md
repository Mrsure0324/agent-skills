---
name: frontend-autopilot
description: Automate frontend page development from Figma designs, API docs, and interaction specs. Supports React, Vue, React Native, Expo, Taro, uni-app, and more. Use when the user asks to develop a page/component from a Figma link, generate frontend code from design and API docs, or initialize a frontend development workflow.
---

# Frontend Autopilot

Automated frontend development workflow: Figma design + API docs + interaction specs → production-ready code.

## When to Activate

Activate this skill when the user:
- Provides a Figma URL and asks to develop a page or component
- Mentions "根据设计稿开发"、"自动化开发"、"frontend autopilot"
- Asks to "初始化前端开发环境" or "准备开发物料"
- References both design files and API documentation together
- Says "帮我开发 xxx 页面"

## Workflow Overview

```
Phase 0: Init → Phase 1: Design → Phase 2: API → Phase 3: Generate → Phase 4: Verify → [Custom Phases]
```

Before each phase, check for project-level extensions (see "Extension Mechanism" below).

---

## Phase 0: Environment Init

Run this phase when entering a new project for the first time, or when the user says "初始化".

### Step 1: Detect Project Stack

Read `package.json` (or `pubspec.yaml`, `app.json`, etc.) to determine:
- Framework: next / react / vue / nuxt / expo / taro / uniapp / flutter
- UI library: antd / element-plus / shadcn / vant / native-base / none
- State management: zustand / pinia / redux / mobx / vuex / none
- Request library: axios / fetch / react-query / swr / umi-request
- Style approach: tailwind / css-modules / styled-components / scss / less

### Step 2: Detect Project Structure

Scan directory tree to identify:
- Component directory (src/components, components/, app/components/)
- Page directory (src/pages, pages/, app/, src/views/)
- API/service layer (src/api, src/services, lib/api/)
- Type definitions (src/types, types/, src/typings/)
- Hooks/composables (src/hooks, src/composables/)
- Existing shared components (scan for reusable UI components)

### Step 3: Read .autopilot.yml (if exists)

Check project root for `.autopilot.yml`. If found, its values override auto-detected values. See "Extension Mechanism" section for full schema.

### Step 4: Scaffold Docs Directory

If `docs/` doesn't exist, create:
```
docs/
├── api/
│   └── _template.md      # from templates.md
└── interactions/
    └── _template.md      # from templates.md
```

### Step 5: Generate Project Rules

If `.cursor/rules/` doesn't have autopilot rules, create `.cursor/rules/autopilot-project.mdc` with detected conventions:
```yaml
---
description: Auto-generated project conventions for frontend-autopilot
alwaysApply: true
---
```
Include: detected stack, directory mapping, naming conventions, existing component inventory.

### Step 6: Output Summary

Present the detected environment to the user for confirmation before proceeding.

---

## Phase 1: Design Parsing

Requires: Figma URL from the user.

### Step 1: Extract Design Context

Call `get_design_context` with the Figma URL's fileKey and nodeId. This returns:
- Reference code (React + Tailwind)
- Screenshot of the design
- Component metadata, Code Connect mappings if available

### Step 2: Analyze Components

From the design context, identify:
- Layout structure (header, sidebar, content, footer)
- Component breakdown (buttons, cards, forms, tables, modals)
- Color palette, spacing, typography used

### Step 3: Match to Project Components

Cross-reference with project's existing component inventory (from Phase 0):
- **Reuse**: existing components that match the design intent
- **Extend**: existing components that need minor modifications
- **Create**: new components not yet in the project

If `.autopilot.yml` has `phases.design.component_map`, use those explicit mappings.

### Step 4: Output Component Plan

Present a component checklist:
```
Reuse: Button, Card, Table (from antd)
Extend: SearchBar (add date range filter)
Create: OrderStatusBadge, OrderTimeline
```

Wait for user confirmation before proceeding.

---

## Phase 2: API Integration

Requires: API documentation in `docs/api/` or referenced via `@` mention.

### Step 1: Parse API Docs

Read the referenced API markdown files. Extract:
- Endpoints (method + URL)
- Request parameters (query, body, path params)
- Response structure (with nested types)
- Error codes and handling

If `.autopilot.yml` specifies `phases.api.openapi_spec`, read the OpenAPI/Swagger file instead.

### Step 2: Generate Type Definitions

Create TypeScript interfaces/types for:
- Request parameter types
- Response data types
- Enum types for status fields, etc.

Place in the project's types directory (detected in Phase 0).

### Step 3: Generate Request Functions

Create API request functions using the project's request library:
- Wrap each endpoint as a typed function
- Include error handling patterns matching the project's conventions
- Add React Query / SWR hooks if the project uses them

Place in the project's API directory (detected in Phase 0).

---

## Phase 3: Code Generation

Requires: Phase 1 (design) + Phase 2 (API) + interaction docs.

### Step 1: Read Interaction Specs

Read `docs/interactions/*.md` or the `@`-referenced interaction file. Extract:
- Page states (loading, empty, error, normal)
- User actions and their effects
- Navigation flows
- Form validation rules
- Conditional rendering logic

### Step 2: Generate Page/Component Code

Combine design (Phase 1) + API (Phase 2) + interactions to generate:
- Page component with layout matching the Figma design
- Data fetching using generated API hooks
- State management for local UI state
- Event handlers implementing the interaction specs
- Loading/empty/error states

Follow the project's patterns from `stack-patterns.md` for the detected framework.

### Step 3: Execute Hooks

If `.autopilot.yml` defines `phases.generate.pre_hooks`, execute them before generation.
If it defines `phases.generate.post_hooks`, execute them after generation (e.g., generate Storybook stories, extract i18n keys).

### Step 4: Lint Check

Run the project's linter on generated files. Fix any auto-fixable issues.

---

## Phase 4: Auto Verification

### Step 1: Open Dev Server

Use Browser MCP to navigate to the dev server URL:
- Auto-detect from `package.json` scripts (dev/start)
- Or use `phases.verify.dev_server` from `.autopilot.yml`

### Step 2: Screenshot Comparison

Take a screenshot of the rendered page. Compare visually with the Figma design screenshot from Phase 1. Report discrepancies.

### Step 3: Console Check

Read browser console for errors or warnings. Report any issues.

### Step 4: Basic Interaction Test

If interaction specs defined clickable elements, verify:
- Buttons are clickable
- Navigation works
- Forms can receive input

### Step 5: Extra Checks

If `.autopilot.yml` defines `phases.verify.extra_checks`, run them:
- `responsive`: resize browser to 375px, 768px, 1440px and screenshot each
- `accessibility`: check for alt texts, aria labels, keyboard navigation
- Custom checks from instructions

### Step 6: Output Report

Present verification results:
```
[PASS] Page renders without console errors
[PASS] Layout matches Figma design
[WARN] Button hover state differs from design
[FAIL] Mobile responsive - content overflows at 375px
```

---

## Custom Phases

After Phase 4, check `.autopilot.yml` for `custom_phases`. Execute each in order:
1. Read the phase's `instructions`
2. Execute the described task
3. Report results

---

## Extension Mechanism

### Priority Order

When determining behavior for any phase:
1. `.autopilot.yml` values (highest priority — explicit user config)
2. `.cursor/rules/autopilot-*.mdc` files (natural language extensions)
3. SKILL.md defaults (this file — fallback)

### .autopilot.yml Schema

The full configuration schema is documented in [templates.md](templates.md). Key sections:
- `stack`: Override auto-detected tech stack
- `structure`: Override auto-detected directory layout
- `phases.<name>.instructions`: Additional instructions merged into the phase
- `phases.<name>.pre_hooks` / `post_hooks`: Run before/after a phase
- `phases.design.component_map`: Explicit Figma → project component mapping
- `phases.api.openapi_spec`: Path to OpenAPI spec file
- `phases.verify.dev_server`: Dev server URL
- `phases.verify.extra_checks`: Additional verification steps
- `custom_phases`: Array of additional phases to run after Phase 4

### .cursor/rules/ Extensions

Users can create rule files for natural language extensions:
- `autopilot-design.mdc` — extra design parsing instructions
- `autopilot-api.mdc` — extra API integration rules
- `autopilot-generate.mdc` — extra code generation conventions
- `autopilot-verify.mdc` — extra verification criteria

Before each phase, check for the corresponding rule file and incorporate its instructions.

---

## Additional Resources

- For document templates and `.autopilot.yml` reference: [templates.md](templates.md)
- For per-framework code patterns: [stack-patterns.md](stack-patterns.md)

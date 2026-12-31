---
name: opensource-source-dissector
disable-model-invocation: true
description: Systematically dissect and analyze open-source projects from source code and produce a self-contained HTML architecture report with Draw.io diagrams rendered as inline SVG. Use when asked to dissect an open-source repo, analyze source code, build a systematic understanding of a project (goals, scenarios, competitors, glossary, architecture, boundaries, tech stack, core flows, data models, supporting modules, quickstart, best practices, popular use cases), or generate a visual HTML technical deep-dive report for a GitHub repository or local codebase.
---

# Open-Source Source Dissector

Analyze an open-source project from the source code level and deliver a self-contained, visual HTML engineering guide. All diagrams are authored as Draw.io Diagram IR, exported to SVG, and embedded inline in the HTML; the report must open offline without any CDN dependency.

## When to Use

- The user wants to understand an open-source repository from the source code.
- The user asks for a systematic breakdown of a project's goals, scenarios, competitors, architecture, boundaries, tech stack, core flows, data models, supporting modules, quickstart, best practices, or popular use-case blueprints.
- The user wants a shareable, visual HTML technical report for a GitHub repo, local codebase, or uploaded source archive.

## Output Contract

- Output root is `dissection-output/<project-slug>/` in the current workspace (not inside the target repository's source tree when the target is another path).
- Final report: `dissection-output/<project-slug>/<project-slug>-source-dissection.html`.
- Source evidence: every architecture, flow, data, and extension claim cites concrete relative file paths and symbol names (classes, functions, interfaces, config keys).
- External claims (competitors, ecosystem, roadmap): cite source URL and access date; if no source is available, label clearly as `[推断]`.
- Never modify the target repository's source/config files; only write under `dissection-output/<project-slug>/`.

## Required Diagrams

Author each diagram as drawio-skill Diagram IR v1 (`schema: "drawio-skill/diagram-ir/v1"`) and export it to `.drawio` + `.svg` via drawio-skill tooling. At minimum produce:

1. `01-concept-map` — core domain terms and relationships.
2. `02-architecture-boundary` — layered architecture, external dependencies, and explicit In-Scope vs. Out-of-Scope boundary.
3. `03-reading-map` — entry points to core implementation files with real relative paths.
4. `04-execution-flow` — end-to-end primary lifecycle / request flow across concrete modules.
5. `05-data-model` — core structs, schemas, state objects, and relationships.
6. `06-extension-map` — supporting modules, shared utilities, extension points, and how they attach to the core.
7. `07-usecase-<slug>` — blueprint for the highest-value popular use case; add more `07-usecase-<slug>` diagrams when scenario topologies differ.

Add more diagrams when details warrant it (for example deployment topology, module dependency, or per-feature flows).

## Workflow

### Step 1: Load Reference Framework and HTML Template

Read both files before starting so content structure and visual styling stay consistent:

1. `references/analysis-framework.md` for the 12-module dissection checklist, diagram requirements, and evidence rules.
2. `assets/report-template.html` for the offline HTML layout, CSS variables, sidebar navigation, and diagram container styles.

### Step 2: Gather Source-Grounded Evidence

1. Identify the source input: local workspace path, uploaded archive, GitHub URL, or project name.
2. Read `README`, license, dependency manifests (`pyproject.toml`, `package.json`, `go.mod`, `Cargo.toml`, `pom.xml`), CI configs, and directory layout.
3. Trace entry points, core orchestration loops, interfaces, data schemas, tests, and extension hooks.
4. For competitors and ecosystem context, use web search/fetch when available and record source URLs + dates; label unsourced claims as `[推断]`.

### Step 3: Execute the 12-Module Dissection

Cover every module in `references/analysis-framework.md` in reading order. Adapt depth to repository size, but never omit boundaries, data definitions, or concrete code anchors.

### Step 4: Produce Diagram IR and Diagram Assets

Create one IR file per diagram under `dissection-output/<project-slug>/diagrams/specs/<diagram-id>.ir.json`:

- Must validate against drawio-skill Diagram IR v1: top-level `schema`, `metadata`, `nodes`, `edges` (plus optional `views`).
- Every node needs `id`, `label`, `kind`, `properties`, and `provenance` (`path`, optional `line`/`symbol`).
- Every edge needs `id`, `source`, `target`, `label`, `kind`, `properties`.
- Never use reserved IDs `0` or `1`.

Write `dissection-output/<project-slug>/03_diagram_specs.json` as the manifest:

```json
{
  "schema": "source-dissector/diagram-manifest/v1",
  "project": "<project-slug>",
  "diagrams": [
    {
      "id": "01-concept-map",
      "title": "核心概念关系图",
      "ir": "diagrams/specs/01-concept-map.ir.json",
      "drawio": "diagrams/01-concept-map.drawio",
      "svg": "diagrams/01-concept-map.svg"
    }
  ]
}
```

When the `diagram-artist` subagent is available, delegate generation/export to it using this manifest. Otherwise run drawio-skill directly: `diagramctl.py build <ir> --from ir -o <id>.drawio`, `validate.py <id>.drawio --score`, then export SVG with the draw.io CLI. Never hand-write `.drawio` XML.

### Step 5: Assemble and Deliver the HTML Report

1. Clone the structure of `assets/report-template.html`.
2. Replace every placeholder token: `{{PROJECT_NAME}}`, `{{PROJECT_ONE_LINER}}`, `{{PRIMARY_LANGUAGE}}`, `{{PROJECT_VERSION}}`, `{{LICENSE}}`, `{{REPO_URL}}`, `{{ANALYSIS_DATE}}`, and `{{SECTION_1_CONTENT}}` … `{{SECTION_12_CONTENT}}`.
3. Replace every `<!-- DIAGRAM: <diagram-id> -->` with a `.diagram-box` containing the raw inline `<svg>...</svg>` (prefixed by `.diagram-title` and followed by `.diagram-source` linking to `./diagrams/<diagram-id>.drawio`). If SVG export failed, embed a `.diagram-fallback` note linking to `./diagrams/<diagram-id>.drawio`.
4. Match the report prose language to the user's prompt language (default Chinese when asked in Chinese), keeping code symbols, filenames, and CLI commands verbatim.
5. Save as `dissection-output/<project-slug>/<project-slug>-source-dissection.html`; if file creation is unavailable, output the complete HTML in one code block.
6. In chat, provide a concise executive summary (positioning, core architecture insight, key differentiator, output path) without repeating the full HTML body.

## Verification Checklist

Before finalizing:

- All 12 modules from `references/analysis-framework.md` are populated with project-specific substance.
- Every architectural, flow, data, and extension claim cites a concrete file path/symbol, or is tagged `[推断]`.
- Competitor claims include source URLs and dates; tech-stack rationale cites manifest/README/ADR evidence or is tagged `[推断]`.
- Boundaries explicitly list both "What it does" and "What it intentionally does NOT do".
- All required diagrams exist: `01-concept-map`, `02-architecture-boundary`, `03-reading-map`, `04-execution-flow`, `05-data-model`, `06-extension-map`, and at least one `07-usecase-<slug>`; each has `.ir.json`, `.drawio`, `.svg`, and a manifest entry.
- HTML embeds inline SVG only; no external CDN/script/style/font references remain.
- Every sidebar anchor `href="#section-id"` matches an actual `<section id="section-id">`.
- No unreplaced `{{...}}` tokens or `<!-- DIAGRAM: ... -->` comments remain.

## Gotchas

- Avoid marketing-copy drift: README slogans explain intent, not implementation; cross-check against entry points, tests, and core modules.
- Do not dump raw files: show compact annotated excerpts (10–25 lines) with file paths.
- Diagram IR nodes/edges need stable semantic IDs and provenance; never invent file paths.
- Do not fabricate competitor details or selection rationale; distinguish source-verified facts from inference.
- Overlooking non-goals is costly: what a project refuses to build is often the fastest way to grasp its architecture.

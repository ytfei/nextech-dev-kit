# 12-Module Source-Code Dissection Framework

Use this framework to ensure systematic, zero-blind-spot coverage when dissecting an open-source project. Every module specifies required substance, source evidence to inspect, and visual artifacts to produce.

All diagrams are authored as **drawio-skill Diagram IR v1** (`schema: "drawio-skill/diagram-ir/v1"`) files (`diagrams/specs/<diagram-id>.ir.json`) and rendered to `.drawio` + `.svg` by drawio-skill (`diagramctl.py build --from ir` → `validate.py` → draw.io CLI SVG export). Every node/edge must carry source `provenance` where applicable. Diagram requirements below name the required diagram IDs.

## Evidence Rules

- Every architecture, flow, data, and extension claim must cite a concrete relative file path plus symbol name (class/function/interface/config key).
- External knowledge (competitors, ecosystem, project history) must cite a 来源 URL and access date; if unavailable, mark `[推断]`.
- Separate `[源码证据]` from `[推断]`; never present a guess as verified fact.
- README/website claims must be cross-checked against code; record discrepancies explicitly.

---

## Module 1: Project Positioning and Problem Scenarios

- **Core Mission**: One-sentence definition of what the project is and the exact pain point it solves.
- **Target Audience**: Who uses it (application developers, platform engineers, data teams, end users) and at what layer of the stack it sits.
- **Concrete Scenarios**: 3 to 5 specific, real-world scenarios with "Before vs. After" pain-point contrast.
- **Source Evidence**: `README`, project description, package metadata, top-level examples.

## Module 2: Competitive Landscape and Differentiation

- **Similar Solutions**: Identify 3 to 5 mainstream peers or adjacent tools in the same problem space.
- **Sources**: For each peer record source URL and access date; if web access is unavailable, explicitly mark the comparison as `[推断]`.
- **Comparison Matrix**: Table comparing Positioning, Architecture Style, Learning Curve, Extensibility, Ecosystem, and Ideal Fit.
- **Core Differentiation**: What architectural or philosophical bet makes this project unique; back with code evidence where possible.
- **Selection Decision Guide**: Explicit "Choose this project when..." vs. "Choose an alternative when..." rules.

## Module 3: Foundational Glossary and Core Concepts

- **Core Terminology**: 6 to 15 foundational nouns, abstractions, and domain terms used across the codebase (e.g., Graph, Node, State, Middleware, Harness, Actor, Operator).
- **Source Mapping**: For each term, give a plain-language definition, why it exists, and the exact file/class/type where it is defined.
- **Required Diagram**: `01-concept-map` — `01-concept-map.ir.json` showing how core concepts compose or depend on each other.

## Module 4: Architecture, Boundaries, and Trade-offs

- **Layered Architecture**: High-level decomposition (Interface/API layer, Orchestration/Core Engine, Domain/Plugin layer, Runtime/Storage/IO layer).
- **Explicit Boundaries**:
  - **In-Scope (What it DOES)**: Core responsibilities owned by the project.
  - **Out-of-Scope (What it DOES NOT do)**: Responsibilities deliberately delegated to external tools or users.
- **Key Architectural Trade-offs**: 2 to 4 deliberate design choices (e.g., simplicity vs. flexibility, in-process vs. distributed, convention vs. configuration) and their consequences.
- **Required Diagram**: `02-architecture-boundary` — `02-architecture-boundary.ir.json` with layered architecture, external dependencies, and explicit In-Scope vs. Out-of-Scope boundary nodes/groups.

## Module 5: Repository Topology and 30-Minute Source Reading Map

- **Directory Structure**: Annotated tree of key directories (omit noise like lockfiles or build artifacts).
- **Critical Entry Points**: Main executable, public SDK export, server bootstrap, and configuration loader with exact file paths.
- **30-Minute Reading Path**: Ordered 4-to-6 step reading guide (Step 1 -> Step N) explaining which file to open first and what question each file answers.
- **Required Diagram**: `03-reading-map` — `03-reading-map.ir.json` linking entry points to core implementation files with real relative paths.

## Module 6: Tech Stack and Selection Rationale

- **Stack Inventory**: Table listing Language/Runtime, Core Frameworks, Key Libraries, Storage/Protocol, Build/Packaging, and Testing/Linting tools (verified from dependency manifests).
- **Selection Rationale ("Why")**: Explain *why* the authors chose this language, key dependencies, and protocol/storage design (performance, ecosystem, ergonomics, zero-dependency goal, etc.). Cite README/ADR/manifests/comments; where the reason is not documented, label it `[推断]`.
- **Dependency Footprint**: Note whether the core is lightweight/zero-dep or batteries-included, and flag heavy optional dependencies.

## Module 7: Core Features, Execution Flows, and Core Data Models

- **Core Capabilities**: Breakdown of the 3 to 6 primary features, each anchored to its implementing modules.
- **End-to-End Execution Flow**: Step-by-step trace of the main lifecycle (e.g., request ingestion -> planning/routing -> execution -> state update -> output/cleanup).
- **Core Data Definitions**: Key structs, classes, interfaces, schemas, or state objects with field-level explanations and source paths. Include concise annotated code snippets.
- **Required Diagrams**:
  - `04-execution-flow` — `04-execution-flow.ir.json` for the main execution lifecycle.
  - `05-data-model` — `05-data-model.ir.json` for core data models, fields, and relationships.

## Module 8: Supporting Modules, Common Utilities, and Extension Mechanisms

- **Supporting Capabilities**: Configuration management, logging/tracing/observability, error hierarchy and retry policies, concurrency/async primitives, caching, security/sandboxing.
- **Common Utilities**: Shared helpers, serialization/parsing layers, IO abstractions, testing harnesses.
- **Extension and Customization Points**: How developers extend the project without forking (plugins, hooks, middlewares, custom adapters, SPI, registries) with exact interface names and file paths.
- **Required Diagram**: `06-extension-map` — `06-extension-map.ir.json` showing supporting modules, shared utilities, extension points, and how they attach to the core.

## Module 9: Quickstart and Minimal Runnable Path

- **Prerequisites**: Exact runtime version, system tools, and API keys/env vars required.
- **Installation**: Canonical install command (prefer the project's recommended package manager).
- **Minimal Working Example**: Clean, copy-pasteable 15-to-40 line code snippet or CLI sequence that demonstrates the core value immediately. Mark whether it was actually executed or copied from docs without verification.
- **Essential Configuration**: Table of the 5 to 10 most important environment variables or config keys with defaults and impact.

## Module 10: Best Practices, Anti-Patterns, and Production Boundaries

- **Best Practices**: 4 to 6 concrete engineering recommendations grounded in the project's design.
- **Anti-Patterns and Pitfalls**: Common mistakes users make, why they fail, and how to fix them.
- **Production Readiness Notes**: Performance bottlenecks, memory/state growth, security boundaries, and scaling limits.

## Module 11: Popular Use Cases and Solution Blueprints

- **3 to 5 High-Frequency Scenarios**: Concrete real-world use cases (e.g., production deployment pattern, integration with adjacent ecosystems, multi-tenant or high-throughput setup).
- **Per-Scenario Blueprint**: Problem statement, recommended component combination, key configuration/code pattern, and trade-offs, with file references where grounded in source.
- **Required Diagrams**: `07-usecase-<slug>` — at least one `07-usecase-<slug>.ir.json` for the highest-value scenario; add one per additional scenario whose topology differs from the base architecture.

## Module 12: Engineering Maturity and Adoption Checklist

- **Codebase Health Signals**: Testing strategy (unit/integration/evals), CI/CD discipline, release cadence, breaking-change risk, and license implications.
- **Adoption Checklist**: Actionable 5-to-8 item checklist for a team evaluating whether to adopt or build on this repository in production.

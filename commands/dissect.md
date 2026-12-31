---
description: Dissect an open-source codebase into an HTML architecture report with Draw.io SVG diagrams
agent: source-dissector
---

Dissect the target repository: $ARGUMENTS

If no path or URL is provided, dissect the current working directory.
Follow the full 4-phase workflow, produce drawio-skill Diagram IR specs for all required diagrams, delegate diagram generation/export to `diagram-artist`, and write the final self-contained HTML report under `dissection-output/<project-slug>/` (do not modify target repository source files).

# Project knowledge graph (graphify): on demand only

graphify can keep a knowledge graph of a project in `graphify-out/` (`graph.json`, `GRAPH_REPORT.md`). Use it only when it earns its cost:
- the user asks for it by name (`/graphify`, "use the graph"), or
- the question is a deep dive that spans many files, such as how components connect across the codebase, "what calls X" through several layers, or "what breaks if I change X".

For everything else, work with your normal tools. Do not load the graphify skill or run a graph command for a small or local task.

When you do use it and `graphify-out/graph.json` exists:
- `graphify query "<question>"` for a scoped subgraph, `graphify path "<A>" "<B>"` for how two things connect, `graphify explain "<X>"` for one concept, `graphify affected "<X>"` for the impact of a change.
- Read `graphify-out/GRAPH_REPORT.md` only for a broad overview.

When it does not exist, do not build it unasked. If a deep dive would clearly benefit, suggest `/graphify .` once. A code-only graph needs no API key: `graphify extract . --code-only`. After you change code in a project that already has a graph, `graphify update .` refreshes it at no cost.

Never commit `graphify-out/`.

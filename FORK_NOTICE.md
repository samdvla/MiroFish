# MiroFish — Dark Mode English Fork

This is a modified fork of [MiroFish](https://github.com/666ghj/MiroFish) by [666ghj (BaiFu)](https://github.com/666ghj).

## Changes from upstream

- **Full dark mode UI** — Dark canvas with glowing graph visualization, glassmorphic panels, consistent dark theme across all views
- **English UI** — All frontend labels, buttons, badges, and status messages translated to English
- **English LLM output** — System instruction forces all AI-generated content (agent personas, reports, posts) to English
- **English backend logs** — Translated user-visible log messages in graph builder, simulation runner, and API endpoints
- **Graph improvements** — Node sizing by connection count, hover focus+context, toggle controls for edge labels and hover focus
- **Dark mode graph** — Black canvas, colored nodes, subtle edge trails
- **Performance** — Removed SVG blur filters, edge labels off by default
- **Retry button** — Added report retry functionality when generation fails (e.g., rate limits)
- **Delete simulations** — Added ability to delete simulations from history
- **Full node names** — Graph labels show complete names without truncation

## Original project

- **Author:** [666ghj (BaiFu)](https://github.com/666ghj) — BUPT / Shanda Group
- **Repository:** https://github.com/666ghj/MiroFish
- **License:** AGPL-3.0 (unchanged)
- **Simulation engine:** [OASIS](https://github.com/camel-ai/oasis) by CAMEL-AI

## License

This fork is distributed under the same **AGPL-3.0** license as the original.
See [LICENSE](LICENSE) for details.

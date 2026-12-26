# Project Instructions

Canonical instructions for AI coding agents working in this repository. Claude Code reads this file directly as project memory. Other agents (Cursor, Codex, etc.) reach it via the one-line `AGENTS.md` pointer.

## Streamlit conventions
*Apply only if this project uses Streamlit.*

- `st.set_page_config(layout="wide", page_title="...")` MUST be the first Streamlit call.
- Use `width="stretch"` (and `width="content"` where appropriate) in new and modified code. **Never** introduce new `use_container_width=True` — it is deprecated. When you touch existing code that uses `use_container_width`, migrate it.
- All mutable state in `st.session_state`. No module-level globals.
- `@st.cache_data` for DataFrames/files; `@st.cache_resource` for DB clients/models.
- Every widget needs a stable, explicit `key=`.
- UI code only in the UI directory (e.g. `app/`). Data logic stays in the non-UI package (e.g. `src/`). Never import `streamlit` from non-UI code.
- User feedback via `st.error()` / `st.warning()` / `st.success()`, not `st.write()`.
- **App layout:** main file (e.g. `app.py`) handles only page config, shared state, sidebar, and tab/radio routing. Each tab/mode lives in its own file exposing a `main(...)` (or `render_*`) function. Default to `st.tabs()`; use a sidebar radio only when asked.

## This repository
Python data/automation/visualization workshop content with a Streamlit slideshow plus per-exercise starter and solution files.
See `README.md` for setup, layout, and usage.

## Internal architecture

[`docs/architecture.mmd`](docs/architecture.mmd) is a hand-authored Mermaid diagram of this repo's own internal structure (exercise content, the `scripts/` build/facilitator tooling, the generated `content/slideshow/` + `live/` bundle, the standalone `content/tips/` / `content/slideshow_ai/` presentations, and the independent `content/streamlit_demo/` + `content/metadata/` apps). Update it in the same PR as any material structural change (an exercise category added/removed, a build script relocated, a new standalone app folder) — same anti-staleness contract as a `.fleet.toml` `description` field. It is not auto-generated and not covered by any test suite.

## Gate ratchets

`scripts/verify-before-ship.ps1` runs the ratchets below. Each is a vendored script configured in its `.fleet.toml` table; the rule, its exit codes and how to fix a hit are in `docs/<name>-ratchet.md`.

After the ratchets and the gate-verdict test the gate runs every `content/metadata/test_*.py` module by discovery (`python -m unittest discover` from `content/metadata/`, which covers the `candidate_status` state-machine proof), then `scripts/validate_exercises.py`, which runs every exercise's `exercise_setup_data.py` then `exercise_solution.py` and fails on any non-zero exit. It writes the generated `content/exercises/*/data/` (untracked) and needs the packages in `requirements.txt`; the CDN-backed outputs are produced but not opened, so their network need is not tested.

- `[static_ratchet]`: `docs/ratchets/code/static-ratchet.md`.
- `[comment_ratchet]`: `docs/ratchets/code/comment-ratchet.md`.
- `[docs_ratchet]`: `docs/ratchets/writing/docs-ratchet.md`.
- `[structure_ratchet]`: `docs/ratchets/code/structure-ratchet.md`. `content/exercises/**` is excluded (solutions are teaching material, written long on purpose); shape `static-site` with the workshop folders under `content/`. Where code goes: `docs/layout.md`.
- `[instruction_ratchet]`: `docs/ratchets/writing/instruction-ratchet.md`.
- `[doc_refs_ratchet]`: `docs/ratchets/writing/doc-refs-ratchet.md`.
- `[dead_code_ratchet]`: `docs/ratchets/code/dead-code-ratchet.md`.
- `[conventions_ratchet]`: `docs/ratchets/code/conventions-ratchet.md`.
- `[runtime_write_ratchet]`: `docs/ratchets/safety/runtime-write-ratchet.md`. The exercises' setup and solution scripts and the demo's mock-data generator write beside their code by design (the gitignored `data/` folders), each call carrying a reasoned `# runtime-write-exempt:` marker.
- `[request_budget_ratchet]`: `docs/ratchets/web/request-budget-ratchet.md`. It scans `content/` for browser code and `scripts/` plus `content/` for Python; the repo serves no HTTP, so `scan-per-request` is off.
- `[personal_data_ratchet]`: `docs/ratchets/safety/personal-data-ratchet.md`. `LICENSE` is excluded.
- `[start_here_ratchet]`: `docs/ratchets/writing/start-here-ratchet.md`. The pages it checks are `docs/start-here.md` and `docs/quick-reference.md`.
- `[glossary_ratchet]`: `docs/ratchets/writing/glossary-ratchet.md`.
- `[port_host_ratchet]`: `docs/ratchets/machine/port-host-ratchet.md`.
- `[clean_tree_ratchet]`: `docs/ratchets/machine/clean-tree-ratchet.md`. The smoke, `scripts/start_smoke.py`, runs both Streamlit apps' main pages in-process.
- `[security_ratchet]`: `docs/ratchets/safety/security-ratchet.md`. semgrep, pip-audit and gitleaks are isolated tools on `PATH`.
## UX surface
- design spec applies: no        # no web app: a workshop slide deck (content/tips/), Streamlit demos and exercises, not a FastAPI + static-PWA UI

## Naming

Before naming anything, read the fleet glossary (`docs/fleet-glossary.md`) and this repo's `GLOSSARY.md`. The glossary ratchet (`fleet_ratchets.glossary_ratchet`) in the gate fails a new use of a word either lists under _Avoid_.

# Godot Version Pin

## Current Version

- Engine: Godot 4.7.2 stable
- Exact build: 4.7.2.stable.official.ed1daf0bf
- Target OS: Windows only
- Local binary: 'D:\Godot\Godot_v4.7.2-stable_win64.exe'
- Checked: 2026-11-28 with `--headless --version`

## Policy

All design, implementation, testing, export, and performance guidance for this
project must target Godot 4.7.2 stable.

If a skill or external reference mentions a different Godot version, treat it as
secondary context. Adapt it to Godot 4.7.2, verify compatibility, or ask the
user before relying on version-specific behavior.

Do not upgrade the target Godot version unless the user explicitly approves the
upgrade. When upgrading, update this file, root `AGENTS.md`, `.godot-version`,
`.agents/docs/technical-preferences.md`, and the project Godot skills together.

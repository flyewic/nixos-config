---
name: malm
description: Manage per-project and global dev environments and DAG tasks with `malm` (`malm.toml`, `malm.luau`, `malm.lock`, tools, native libraries, backends, tasks, ephemeral shells, validation, and cache cleanup). Use when adding, removing, updating, searching, running tasks, or troubleshooting packages or dev environments managed by `malm`.
---

# malm

Before using `malm`, run `malm --skill` to read the current built-in manual for the installed version.

For authoritative field schemas, Luau `@malm` types, and backend docs, run:

- `malm explain` (or `malm --json explain`) to list all topics and types
- `malm explain <topic>` (e.g. `malm explain task`, `malm explain ctx.fs`, `malm explain malm.toml`, `malm explain backends`)

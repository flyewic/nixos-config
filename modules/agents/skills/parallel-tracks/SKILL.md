---
name: parallel-tracks
description: "Orchestrate parallel feature tracks in separate git worktrees and Herdr tabs, each running an interactive coding agent through a spec, user-grill, implement, review-swarm, test, profile, and PR lifecycle. Use when splitting a roadmap into concurrent branches with one agent per track."
---

# Parallel Feature Tracks Workflow

Use this workflow to launch independent feature tracks in parallel. Each track runs in its own git worktree, branch, and Herdr tab with an interactive coding agent.

## Prerequisites

1. Load the `herdr-core` skill and run `hc --skill` and `herdr-app --skill`.
2. Load the `worktrunk` skill if `wt` is available.
3. Sync the base branch before creating worktrees:
   ```sh
   git checkout main && git pull --ff-only origin main
   ```

## Step 1: Partition Tracks

Separate requested tracks into two groups:

- **Parallel tracks:** Tracks that touch disjoint modules or subsystems. Create one worktree and one Herdr tab for each.
- **Queued tracks:** Tracks that modify the same core files or depend on APIs from another track. Do not start these until their dependency merges.

## Step 2: Create Worktrees

Create one worktree and branch per parallel track from the synced base branch:

```sh
wt switch --create <branch> --no-cd
git worktree list
```

Record the absolute path of every new worktree.

If `wt` stops for hook approval, stop and ask the user to run `wt config approvals add`. Never pass `--yes` on the user's behalf.

## Step 3: Write Track Prompt Files

Write one prompt file per track in a scratch directory instead of passing multi-line prompts inline in shell arguments.

Every track prompt must include:
1. The exact absolute worktree path and branch name.
2. The track scope and any downstream tracks it must stay compatible with.
3. A requirement to check the **latest** releases of relevant reference projects during research.
4. The exact 8-step lifecycle below.

### Required 8-Step Lifecycle

Include these eight steps in order inside every track prompt:

1. **Research and draft spec:** Inspect the codebase and research current reference designs. Write the spec (and an ADR if the track introduces an architectural choice).
2. **Stop and grill the user:** Ask focused questions on design choices, API ergonomics, and trade-offs. Do not start implementing until the user replies.
3. **Fix spec:** Update the spec and ADR to match the user's answers.
4. **Implement:** Build the track following repository rules, architecture boundaries, and documentation standards.
5. **Review swarm:** Run a multi-angle review (memory safety, security, concurrency, build gating, ergonomics, and docs) and fix findings.
6. **Test:** Run unit tests, sanitizer suites, linters, doc checks, and feature-flag builds.
7. **Profile:** Measure CPU, GPU, memory, latency, or bandwidth when the track affects runtime performance.
8. **Open PR:** Push the branch and open a pull request against `main`.

## Step 4: Open Herdr Tabs and Start Agents

1. Run `herdr-app ls` and find the target space ID.
2. Open one tab per parallel track with `--focus false` so focus does not jump:
   ```sh
   herdr-app do tab.new \
     --space <space-id> \
     --name "<tab-name>" \
     --folder "<worktree-path>" \
     --focus false
   ```
3. Start an **interactive** agent in each new terminal using `hc send <terminal> "<command>"`. Never use one-shot print flags (`-p` or `--print`) because the agent must stop and interact with the user during the grill step.
   - **Antigravity (`agy`):** Always pass `-i` (`--prompt-interactive`). Never pass a prompt as a bare positional argument.
     - In `fish`: `agy -i (string collect < /abs/path/to/prompt.txt)`
     - In `bash` or `zsh`: `agy -i "$(cat /abs/path/to/prompt.txt)"`
   - **Claude Code (`claude`):** Pass the prompt file interactively (or use `herdr-app do tab.new --argv '["claude"]' --task ...`).
4. Check `hc ls --table` and run `hc read --lines 20 <terminal>` on at least one tab to verify the agent started cleanly.

## Step 5: Respect Trust and Permission Prompts

If a newly launched agent pauses on a workspace trust prompt, `direnv allow`, or tool permission prompt, do not confirm it on the user's behalf. Leave it waiting and report it to the user.

## Step 6: Report Status

Send the user a concise summary containing:

1. A table with Tab name, Terminal ID, Branch, Worktree path, and Scope.
2. Any queued tracks and what they depend on.
3. Any trust or permission prompts waiting for user confirmation.

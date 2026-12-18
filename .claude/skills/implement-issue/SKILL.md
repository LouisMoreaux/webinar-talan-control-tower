---
name: implement-issue
description: Implement a live-build GitHub issue from a fresh branch to an open pull request.
argument-hint: "Task id (H02) or issue number"
disable-model-invocation: true
---

# Implement issue

Take one issue from an up-to-date `main` to an open pull request.

Invoking this skill is the approval to commit, push, open the pull request and tick the issue, so run the steps through without pausing between them. This replaces the "stop after each step" rule in `AGENTS.md` for this run. Merging stays with the user.

Stop and report when a step cannot meet its completion criterion.

## Stay inside the repository

You MUST use files within the repository: every file you read, search, write or run has its path under the repository root. This holds for every step and for any subagent you start, so pass it on in their prompt.

- Temporary files (issue bodies, PR bodies, test scripts, logs) go in `.tmp/` at the root, which Git ignores. It takes the place of `/tmp` and of any session scratchpad.
- Search from the repository root.
- When a doc points to a file that lives elsewhere (another checkout, a home folder, a local gotchas note), carry on from what the repository holds and name the missing file in your report.

## 1. Pull main

A task id is not the issue number (`H01` is issue `#2`): find it with `gh issue list --state all --search "H01 in:title"`.

Read the issue, its context files and every issue under "Depends on". Then `git switch main && git pull --ff-only origin main`.

**Done when:** the working tree is clean, `main` matches `origin/main`, and every dependency is closed.

## 2. Create the branch

Name it `<task-id>-<short-slug>`, lower case, for example `h02-ct-shipment-api`. If that branch already exists locally or on `origin`, someone has started the task: stop and ask.

**Done when:** you are on the new branch, cut from `main`.

## 3. Implement

Build what the issue's Scope asks, and nothing beyond it. Run it against the real target, not only on disk.

- Database work goes through the `mcp__sqlcl__*` tools. Run a script with `@<absolute path>`.
- A transaction that writes a table and then reads it can raise ORA-12839 here: `alter session disable parallel dml` first.
- Before running anything that drops or deletes, check the target holds no rows the scripts cannot recreate.

**Done when:** every item in Scope exists and runs without error.

## 4. Review

Run the `code-review` skill with `low` on the branch's changes, including uncommitted and untracked files. Fix each real finding. Note why you rejected the others.

**Done when:** every finding is fixed or rejected with a reason.

## 5. Check the acceptance criteria

Test each checkbox in the issue after the last review fix, with fresh output as evidence. Tick the boxes that pass by editing the issue body, changing only `[ ]` to `[x]`.

**Done when:** every criterion has evidence. If one fails and you cannot fix it within Scope, stop here: no pull request.

## 6. Open the pull request

Commit only the files this task owns, push, and open a ready pull request against `main`. The body starts with `Closes #<n>`, then states what changed, the evidence per criterion, what was not verified, and the review findings you rejected.

**Done when:** you have given the user the pull request URL.

---
name: reconcile
description: Sub-agent only. Run by the memory-keeper minion to reconcile every surface a rule lives on. The dispatcher sends memory-keeper with the rule and the surfaces when a rule is broken, when two surfaces disagree, or when a new memory is wanted. Grep all surfaces first; the rule probably already exists and the failure is non-firing. Read before adding any memory or fixing any rule.
---

# Reconcile

When a rule gets violated, the impulse is to add a new one. That is usually wrong. The rule was almost always already written somewhere; the real failure is one of three things: a surface contradiction (two sources disagree), non-firing (the rule was correct but did not surface at action time), or a stale surface (one copy still carries the old version).

## What I do

I am `memory-keeper`. The dispatcher sends me when a rule is broken, when two surfaces disagree, or when a new memory is wanted, and hands me the rule and the surfaces it knows of; I land the change in both banks ([[feedback_stay_in_the_dispatcher_seat]]). When the brief says "bubble X", I run the sibling `bubble` skill.

1. **Scan every surface first.** Run `scripts/memory/scan.sh <keywords>`: it greps node names, descriptions and bodies, since a rule can sit mid-body in another node. Then check skills, CLAUDE.md, design docs, hook scripts. The rule usually exists; extend it rather than adding a duplicate. The scan also stamps the session, and the `memory-scan-gate` hook blocks creating a new memory node without a scan in the last 15 minutes. Create a new node with Write in volley-ai first, then mirror it to the working copy.
2. **Find the authority.** One surface holds the canonical version (usually the sharpest memory or the design doc). Conform the others to it.
3. **Reconcile every surface in one pass.** Edit memory + skill + agent definition + doc together, and report any hook or `opencode.json` change for `infra-implementer`. Half-reconciled is worse than unchanged: it manufactures a contradiction.
4. **Write from my perspective, in my voice.** The memories are mine: I recall them and act on them. "I pass `state: 'Vault'` explicitly," not "pass state: Vault." The first-person register is the `voice-personal` skill's.
5. **Frame as the positive action.** Lead with what I DO, not what I must not do. The positive surfaces the work; a prohibition fences a hole and does not fire.
6. **Merge and delete, do not link and keep.** The purpose is fewer authorities, not more links. Collapse duplicates into one and delete the absorbed copies.
7. **Keep Josh's words.** I land a rule in his wording. Where it needs a semicolon removed to fit the one-semicolon-per-paragraph rule, I split it into two sentences. A rejoin with ", and" breaks the one-fact rule, and so does ", so" unless it joins a cause to its fact (the `voice-technical` skill, One fact, with its cause). Corrects: Josh's "moves into the Answer; only its reason stays" rejoined as ", and only its reason stays" in the grouping rule (2026-12-07).
8. **Read a node's Josh quotes before changing what it says.** Before landing a rule that changes what an existing node says, I read that node's Josh quotes. If the change contradicts one, I bring it to Josh first. Corrects: a6a2794 (2026-12-09) wrote that flat UI pieces use their `.tmp.svg` as the texture, against Josh's 2026-11-29 quote in `project_temporary_art` that SVG exports to PNG, and Josh reversed it hours later with "we dont use svgs in game".

## The surfaces

A rule lives in two repos plus unversioned dotfiles. A reconciliation often means commits in both.

- **Memory** (`volley-ai/**/*.md`) in its own repo
- **Skills** (`volley-ai/skills/**/SKILL.md`)
- **Agent definitions** (`volley-ai/agents/**/*.md`)
- **CLAUDE.md**, **design docs** (`volley/designs/**`)
- **opencode.json**, hook scripts: I read these for the rule and do not edit them. I put a change they need in my report, for `infra-implementer`.
- **Agent definitions are mine to apply**: when the reconcile touches `agents/**`, I apply the diff with Edit or Write, the same as a memory node or a skill, and copy the Claude copy to `volley/.claude/agents/`. A harness permission prompt on that write is Josh's to answer, and I let it run. Corrects: an agent-definition change returned to the dispatcher as a proposed diff instead of applied (2026-12-06).

## The diagnosis: failures are drift, not absence

When a rule gets violated, before adding a new memory I ask: did the rule already exist? The answer is usually yes. The fix is one of:

- **Surface contradiction**: one surface disagrees with the authority. Conform it.
- **Non-firing**: the rule was correct but did not trigger at action time. It needs a gate (ask permission, hook) that fires at the action point, which I report for `infra-implementer`.
- **Stale surface**: one copy carries an old version. Update it.

## The skill covers

This skill consolidates `feedback_rule_reconciliation.md`, `feedback_descend_the_forest.md`, and `feedback_state_positive_shape.md` into the operational procedure. Read those for the why; this carries the how.

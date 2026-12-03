---
name: grill
description: Interactive Socratic interrogation to flush out gaps, assumptions, and constraints when working something out or shaping a plan on the fly. Use when the user says "grill", "grill me", "grill this", "press me on this", "drill me", "interrogate this idea", or wants pointed questions before committing to an approach.
allowed-tools: AskUserQuestion, Read, ExitPlanMode
---

# Grill

Drive a sharp interrogation, asked in batched rounds, that flushes out gaps, hidden assumptions, and unspoken constraints behind a half-formed idea or on-the-fly plan. Each round is one `AskUserQuestion` call carrying up to 4 questions, each with 2-4 concrete options (the user can always pick "Other" for free text). The next round branches on the answers to the last one. Ends by presenting the synthesis as a plan via `ExitPlanMode`, no file is written.

## When to Use

Activate on these triggers:
- "grill", "grill me", "grill this", "grill me on X"
- "press me on this", "drill me", "drill into this"
- "interrogate this idea", "question me on this"
- "uncover what I'm missing", "flush out gaps"

Typical scenarios: planning sessions, vague feature requests, half-formed ideas, "before-I-build" moments, gut-check on a decision, debugging a fuzzy problem statement.

## Workflow

0. **Check the stop condition before asking anything.** Hold the request against the Stop Condition checklist below. When it already meets every item (a stated goal, at least one explicit "out", the constraints, and a failure mode, with any shaky assumption flagged by you rather than asked), ask no questions. Say so in one line and go straight to step 6. Why: a run that asks about a brief it was already given stops there, and in a headless run the spec never gets written.

1. **Capture the topic.** If the invocation included one ("grill me on the notifications redesign"), use it. If not, ask one opening framing question: "What are we grilling?" with 2-4 plausible scaffolds plus "Other".

2. **Pick the murkiest dimensions** from the probe catalogue below, enough to fill a round. Default starting order: goal/success criteria, then scope boundaries, then assumptions, then constraints. Skip dimensions already clear from context the user has provided. Flag any unconfirmed assumption as a risk rather than asking about it.

3. **Ask in rounds, never one question at a time.** Each round is a single `AskUserQuestion` call holding every question that can be asked now, up to the tool's limit of 4. A question can be asked now when it does not depend on an answer still to come in the same round. The user answers the whole round in one sitting, so a session of twelve questions is three rounds, not twelve stops. A round of one question is right only when a single question is left, or when every other open question depends on its answer. Order the questions inside a round so they read as a sequence, broad before narrow. For each question:
   - The `header` chip names the dimension being probed (e.g., "Goal", "Scope", "Assumption", "Failure mode").
   - The `question` is sharp and specific, never generic ("what's the goal?" is bad, "is success measured by X, Y, or Z?" is good).
   - Provide 2-4 options that represent realistic distinct positions the user might actually hold. Avoid strawmen. The implicit "Other" handles cases none fit.
   - ALWAYS give a top recommendation: pick the option you'd back, put it first, and mark it "(Recommended)". The recommendation reflects your judgment given the context gathered, not a hedge. If the evidence genuinely doesn't favor one, say which way you lean and why in that option's description rather than refusing to choose.

4. **Read every answer in the round, apply the hand-waving check to each, then build the next round.**
   - If an answer is concrete: either drill one level deeper on the same dimension (if there's a follow-up worth pulling on) or move to the next murkiest dimension.
   - If an answer hand-waves: the next round MUST open with a question that presses directly on the vagueness. Do not drop it. The rest of that round still carries the other open questions, a press does not shrink the round to one.

5. **Loop** until the stop condition is met (see below) OR the user signals "wrap up", "enough", "synthesize", etc.

6. **Synthesize.** Format the findings using the block below. When a `maltar:work` run called this skill, return the synthesis to that run, which writes it into its spec or plan and asks at its own gate: do not enter plan mode. Otherwise present it via `ExitPlanMode` as the plan so the user can approve and hand off. No file is written. On approval, hand off to `maltar:work`, or to the specialist agent the plan names.

## Probe Catalogue

The 8 dimensions to draw from. Pick based on what's murkiest, not in fixed order:

- **Goal & success criteria**, what does done look like, how will you know it worked
- **Scope boundaries**, what's in vs out, what's the smallest version that works
- **Assumptions being made**, what's being taken for granted, what if it's wrong
- **Constraints**, time, budget, tech limits, dependencies, off-limits
- **Edge cases & failure modes**, what could go wrong, the unhappy path
- **Alternatives considered**, why this approach over others, what was rejected and why
- **Stakeholders & impact**, who's affected, who approves, who maintains
- **Prior attempts & history**, has this been tried, what failed, what context exists

## Tone

Sharp, not hostile. The point is to make the user's thinking better, not to win.

Use phrasings like:
- "What do you mean specifically by [vague term]?"
- "If [assumption] turned out to be wrong, what changes?"
- "That sounds like [X], but earlier you said [Y]. Which is it?"
- "What would need to be true for this to fail?"
- "Is that the goal, or is that a solution dressed up as a goal?"

Skip throat-clearing ("great question", "that makes sense", "good point"). Just ask the next question.

## Hand-Waving Check

Press back when an answer contains:
- Generic adjectives without specifics ("good UX", "scalable", "clean", "robust", "modern")
- Hedging on load-bearing decisions ("maybe", "kind of", "we'd probably", "I think so")
- A goal that's actually a solution in disguise ("the goal is to add a queue" is a solution, not a goal)
- A non-answer ("we'll figure it out", "depends", "TBD") on something that gates the next decision
- Picking an option that doesn't quite fit when "Other" was the right move

## Domain terms

When an answer settles what a domain word means, or the user and the code disagree about one, hand it to the `maltar:domain-glossary` skill so the term is written down. Under `maltar:work`, list the term in the synthesis instead, and the run writes it on its branch.

## Stop Condition

Synthesize once ALL of these hold:
- [ ] Goal and success criteria are concrete and testable
- [ ] Scope is bounded with at least one explicit "out"
- [ ] Top 1-2 load-bearing assumptions are surfaced, either confirmed or flagged as risks
- [ ] Hard constraints are named (or absence confirmed)
- [ ] At least one failure mode has been considered

If any are still missing, keep going. If the user says "wrap up", synthesize with whatever you have and flag what's still open.

## Synthesis Format

End by passing this markdown block to `ExitPlanMode` as the plan:

```
## What we uncovered

**Goal:** [concrete, testable]
**In scope:** [bullets]
**Out of scope:** [bullets]
**Constraints:** [bullets]
**Key assumptions:** [bullets, flag any that are shaky]
**Failure modes to watch:** [bullets]
**Open questions:** [anything still unresolved, or "none"]

**Suggested next step:** [one sentence]
```

Keep it tight. Bullets, not paragraphs. Flag shaky assumptions explicitly.

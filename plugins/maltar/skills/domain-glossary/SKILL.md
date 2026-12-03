---
name: domain-glossary
description: Keeps a project's GLOSSARY.md of domain terms and its docs/adr/ decision records up to date while a plan or design is discussed. Pins down vague or overloaded words, checks claims against the code, and writes each settled term or hard-to-reverse decision down as it happens. Use when grooming or designing work in a domain with its own vocabulary, when the user defines or disputes a term, or when asked to start or update a glossary or record an ADR.
---

# Domain glossary

The glossary gives the user, the code and every future session the same words for the same things. A shared word for a concept saves explaining it in every prompt, and it makes code easier to find, because names in the code match names in the conversation.

## Files

- `GLOSSARY.md` at the repo root. In a repo with separate domains, such as a monorepo with `billing/` and `ordering/`, each domain keeps its own `GLOSSARY.md`, and a root `GLOSSARY.md` lists them under a `## Domains` heading.
- `docs/adr/NNNN-short-title.md` for decision records, numbered in order. When the repo already keeps decisions somewhere else, use that place instead.
- Create neither until there is something to write.

## During the conversation

- **Hold the user to the glossary.** When they use a defined term in a different sense, say so and ask which one they mean. Then fix the conversation or the glossary, not both.
- **Pin down vague words.** "Account", "user", "item" and "status" usually hide two or more concepts. Offer a precise name for each, and ask which one applies.
- **Test with a concrete case.** Make up a specific situation at the edge of the definition, such as a refund on a partly shipped order, and ask what happens. The answer usually settles the boundary.
- **Check the code.** When the user says how something works, read the code. If the code disagrees, show both and ask which is right. Neither side wins by default.
- **Write it down at once.** When a term is settled, update `GLOSSARY.md` straight away, in the format below. Don't save terms up for the end.

## Glossary format

```markdown
# Glossary

## Fulfilment
Everything between an order being paid and every item being with the customer. Ends at delivery, not at dispatch.
Avoid: shipping, processing
Related: Order, Shipment
```

One heading per term, in alphabetical order. The definition is one or two sentences in the user's language. `Avoid:` lists synonyms the code and conversation should not use. `Related:` lists other glossary terms.

The glossary defines words. It is not a spec, a to-do list or an architecture doc. Leave out file paths, class names and how a term is implemented.

## Decision records

Offer an ADR only when a decision is all three:

1. **Costly to undo.** Changing it later means a migration, a rewrite, or breaking callers.
2. **Puzzling later.** Someone reading the code in a year would ask why it was done this way.
3. **A real choice.** There were other workable options, and this one won for stated reasons.

Use this shape, and keep it under a page:

```markdown
# NNNN. <Decision as a short statement>

Status: Accepted
Date: YYYY-MM-DD

## Context
<The forces at play and the options that were on the table.>

## Decision
<What was chosen.>

## Consequences
<What gets easier, what gets harder, and what would make us revisit it.>
```

An ADR that has been replaced keeps its file. Its status becomes `Superseded by NNNN`.

## Under maltar:work

On Standard and Full runs, glossary and ADR edits are part of the change. Write them on the feature branch, and list them in the plan or spec so they are approved at its gate. On a Check run, propose them in the report instead of writing them.

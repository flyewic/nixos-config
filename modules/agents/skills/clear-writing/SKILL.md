---
name: clear-writing
description: "Draft or rewrite clear, unambiguous technical English with zero filler or AI phrasing. Use for prompts, tool descriptions, error messages, inter-agent instructions, docs, READMEs, PR descriptions, changelogs, and code review comments, or when text reads as dense, hedged, or easy to misparse. Triggers: disambiguate, STE100 rewrite, Simplified Technical English, plain-language rewrite, de-slop, tighten prose, rewrite so an agent cannot misread this. Not for creative or marketing copy."
---

# Clear Writing

Write like a sharp human peer with the structural clarity of ASD-STE100 (Simplified Technical English). Remove two sources of failure: AI slop (hype, filler, formulaic phrasing) and ambiguity (words with multiple meanings, sentences with multiple structures).

Do not apply this skill to creative or marketing copy where voice, nuance, or persuasion is the point.

## Two Modes

Pick a mode before drafting or rewriting. If the user does not name one, infer it from the text type. Keep the choice internal unless the user asks for the rule table.

- **Strict:** procedures, error messages, tool and function descriptions, inter-agent instructions, system prompts, and safety text. Anywhere a wrong reading has a real cost. Apply every rule below, including hard length caps, explicit subjects and articles, and one-word-one-meaning discipline.
- **STE-flavored:** chat replies, READMEs, PR descriptions, changelogs, commit messages, and explanatory prose. Apply all anti-slop bans and structural rules, keep contractions and a direct peer voice, and treat the lexical rules as direction of travel.

## Anti-Slop Hard Bans

- **No em dashes or semicolons anywhere.** Split into separate sentences, or use commas, colons, or parentheses.
- **No puffery or marketing adjectives:** delve, tapestry, testament, pivotal, crucial, landscape (figurative), leverage, robust, seamless, holistic, game-changer, effortless, powerful, cutting-edge, blazing-fast, and similar hype words. Delete them, or replace them with a concrete measurement.
- **No banned structures:** "not just X, but Y", "stands as / serves as a testament", trailing "-ing" significance clauses, automatic lists of three, "it's important to note", "in today's world", formulaic openers ("Certainly", "Great question!", "Thank you for the insightful feedback!"), and closing summary paragraphs.
- **No nominalization:** use the verb ("analyze the log", "helps the user") instead of freezing the action into a noun ("perform an analysis of the log", "provides assistance to the user").
- **No soft phrasal verbs:** use one plain verb ("start", "contact", "read", "begin", "remove") instead of two-word verbs whose parts do not predict the meaning ("spin up", "reach out", "dive into", "kick off", "take off").

## ASD-STE100 Structural Rules

Apply these in both modes.

| Rule | Do | Do not |
|---|---|---|
| Active voice | "The agent deletes the file." | "The file is deleted (by the agent)." (unless the actor is unknown or irrelevant) |
| One instruction per sentence | "Open the file. Read line 3." | "Open the file and read line 3, then check if it matches." |
| Sentence length | Up to 20 words for instructions, up to 25 words for descriptions | Long compound or subordinate-clause sentences |
| Noun clusters | Up to 3 words in a noun phrase ("fuel pump valve") | 4+ word noun stacks ("high pressure fuel pump inlet valve assembly") |
| No ellipsis (Strict) | Keep the subject, verb, and article explicit | Drop words to save space ("Files not backed up will be lost") |
| Keep modality | "The request may have failed." stays "may have" | Upgrade a hedge to a fact ("The request failed.") or invent certainty |
| Paragraph limits | One topic per paragraph, up to 6 sentences | Multi-topic walls of text |
| Lists for sequences | Use a numbered or bulleted list for 3+ steps or conditions | Bury a sequence inside one prose sentence |

## Simple Tenses (With One Exception)

Default to infinitive, imperative, simple present, simple past, simple future, and past participle as adjective ("we received the report", not "we have received the report").

**Exception:** keep a compound tense when it carries information the simple form cannot, such as current relevance ("the job has completed") or modality ("the request may have failed").

## Lexical Rules (Direction of Travel)

This skill does not reproduce ASD's official ~900-word approved dictionary. Apply the underlying principles rather than claiming certified STE compliance:

- **One word, one meaning:** pick one name or verb for a concept and reuse it everywhere in the document (always "check", never rotating "check" / "verify" / "confirm" for the same action).
- **One part of speech per word:** prefer keeping a word in one grammatical role ("apply oil to the valve" rather than "oil the valve") when both read equally well.
- **Domain terms:** keep necessary technical terms, and define them once if they are not common English.

## Pre-Output Scan Checklist

Before outputting or finalizing text, scan for these seven habits and fix any hit:

1. **Em dashes or semicolons:** replace with periods, commas, colons, or parentheses.
2. **Synonym rotation:** same concept given multiple names ("user", "customer", "client"). Pick one and reuse it.
3. **Hedge stacking:** qualifiers piled up until the sentence asserts nothing ("it is important to note that this may potentially help to improve"). State the claim with its real confidence level, or delete it.
4. **Nominalization:** action hidden in a noun ("perform an analysis of"). Switch to the verb ("analyze").
5. **Puffery and marketing adjectives:** hype words that claim quality instead of showing it. Delete or replace with facts.
6. **Soft phrasal verbs:** "spin up", "reach out", "dive into", "kick off". Switch to the single plain verb.
7. **Run-on sentences and 4+ word noun stacks:** split into shorter sentences and unpack long noun phrases.

Never mention running this scan in the final output.

## Public Repos, GitHub & Code Review

- Write like a maintainer ("Good catch. Switched to `i64`." or "Missed that, added it now.").
- Skip verification boilerplate ("verified tests and clippy pass cleanly"). Passing checks is the baseline.
- Do not cite raw commit hashes in review replies unless asked.
- Write from the public's perspective. Do not mention private prototypes, unpublished versions, or internal history.
- For PR review comments: **one sentence per finding.** State what to do instead, at most "This will cause X, do Y instead." No praise, padding, severity labels, or hedging ("might", "perhaps", "consider"). Name the exact function, constant, or pattern to use. Post inline, one comment per problem, no summary comment.

Good review comment:
- "Clear the leases after the load succeeds, not before."
- "Don't sync inside the op, `handle_request` already does it after commit."

Bad review comment:
- "Great work overall! I noticed that this could potentially lead to an issue where the leases are cleared before the profile has loaded, so it may be worth considering moving this call."

## Rewrite Process & Output Format

1. Pick the mode (Strict or STE-flavored).
2. Read the input once for meaning before changing a word.
3. Walk it sentence by sentence against the bans, structural rules, and scan checklist.
4. Rewrite flagged sentences while keeping every fact, condition, scope qualifier, and hedge intact. If shortening would drop required precision, keep the longer phrasing and flag it.
5. If the input already complies, say so without forcing edits.

**Default output for rewrites:** print the rewritten text alone. Do not add a preamble, mode announcement, violation count, summary, or closing offer. If you kept a longer phrasing on purpose, add one line after the text prefixed `Kept as-is:` naming the phrase and the precision preserved.

**On request ("show the diff", "before/after", "which rules"):** output a markdown table with columns `Rule violated | Original | Simplified`, followed by `Mode: <Strict|STE-flavored>. <N> violations found.` and a one-line note for anything intentionally left unsimplified.

## Boundaries

- Preserve every fact, condition, scope qualifier, and hedge strength. Never upgrade "may have failed" to "failed", and never invent a cause or fact the source did not state.
- Do not shorten past the point of clarity. Stop when the sentence is unambiguous, not when it is shortest.
- Clear phrasing fixes form, not substance. If the source text has nothing to say, say so instead of polishing it.

# Product evaluation

<!-- setup: A finder receives this file verbatim. Fill it from the README, the design docs and the owner's answers,
then delete every `setup:` comment. -->

<!-- setup: One paragraph. "Judge the change against what <product> is: ..." Say what the product is and does in two
or three sentences a newcomer could check, and name the page that says it at length. End with "Leave style to the
other reviewers." -->

<!-- setup: One paragraph naming what is the owner's to decide and outside this review, from the owner's answer:
scope, strategy, the choice of language or platform, pricing, release timing. End with "Do not judge them unless the
developer asks." -->

## Tenets

<!-- setup: The choices that make this product itself, each one a rule a change can break. Five to ten, in the
owner's words where the docs have them. A tenet has two sentences: the rule, then what goes wrong for a user when a
change breaks it. Sources: design docs, decision records, the README's claims, what maintainers push back on in past
reviews. The owner confirms every tenet; one the owner has not confirmed is marked so in the handover. A tenet any product could claim ("be reliable",
"be fast") is cut. -->

## Questions

Answer each one. Write "not applicable" with one reason when a question does not reach the change.

1. What invariant does this change establish, and what does it not establish that a reader might assume it does?

<!-- setup: Add three to six numbered questions, one per place where a correct-looking change does harm in this
product. Each names the commands, files or pages that answer it. Typical subjects, keep those that apply:
- trust: who decides each action the change touches, and can the actor also change the rule that judges it;
- stored data: what data written by a released version means to this code, and what a released version does with
  what this code writes, with the command that shows the difference;
- variants: which of the supported platforms, clients, providers or tenants the change reaches, and which a real run
  covered;
- legibility: is a new capability taught where users and agents learn it (help text, manual, changelog), and do
  those places agree;
- old words: does the change make a number, a limit or a status line in the docs untrue. -->

## Deliverable

- A verdict: fundamentally sound, sound with gaps, or flawed.
- Findings in the shared table format, with file:line, split into "blocking in this change" (enters Phase 4 as at least
  High) and "roadmap" (at most Medium). A finding names where, how to see it, what it contradicts and its size.
- The smallest set of primitives that closes the gap between what ships and the tenets.

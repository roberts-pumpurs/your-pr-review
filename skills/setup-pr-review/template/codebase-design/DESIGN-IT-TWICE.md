# Design it twice

The first interface is rarely the best one (Ousterhout, "Design It Twice"). Use this when the interface of a chosen
module is worth comparing. Uses the vocabulary in [SKILL.md](SKILL.md).

## 1. Frame the problem

Write for the user: the constraints any interface must meet, the dependencies and their kind
([DEEPENING.md](DEEPENING.md)), the patterns and owners in [CODEBASE.md](CODEBASE.md) that apply, and a short code
sketch in the repository's own language that makes the constraints concrete. Say that the sketch is not a proposal. Show
it, then go on to step 2 without waiting.

## 2. Design in parallel

Start three or more subagents at once, each with a clean context and its own technical brief: the file paths, the
coupling, the kind of each dependency, what sits behind the seam, [SKILL.md](SKILL.md) and [CODEBASE.md](CODEBASE.md).
Give each a different constraint, so that the interfaces differ in kind:

- the smallest interface, with one to three entry points;
- the most flexible one, open to extension;
- the one that makes the most common call trivial;
- ports and adapters, when a dependency is remote.

Each returns the interface with its invariants, ordering and error modes; a call from a real caller; what it hides; its
adapters; and where its leverage is thin. With no subagent tool, write the designs one after another.

## 3. Compare and recommend

Present the designs one at a time. Compare them on depth, locality and where the seam sits. Then recommend one, or a
combination, and say why.

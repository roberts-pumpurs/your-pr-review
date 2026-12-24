# Deepening

How to turn a group of shallow modules into a deep one safely. Uses the vocabulary in [SKILL.md](SKILL.md).

## Dependencies decide the tests

Sort the group's dependencies. "Test stand-ins" in [CODEBASE.md](CODEBASE.md) names what this repository already has for
each kind. Use that before you build another.

1. **In-process.** Pure computation and state in memory. Merge the modules and test through the new interface. No
   adapter is needed.
2. **Replaceable locally.** A dependency with a stand-in that runs in the tests, such as a temporary database or an
   in-memory file system. The seam stays internal, and the module's interface has no port for it.
3. **Remote and owned.** Your own service or process across a connection. Put a port at the seam. The deep module holds
   the logic, and the transport is an adapter: the real one in production, an in-memory one in tests.
4. **External.** A service you do not control. The module takes it as a port, and tests give it a stand-in built from
   captured responses.

## Seams

- Add a port when at least two adapters are justified, usually production and test.
- A deep module may have internal seams that its own tests use. Keep them out of the interface.

## Tests

Replace, do not layer:

- Write tests at the deepened module's interface, and assert on what a caller can observe.
- Then delete the tests of the shallow modules it absorbed.
- A test that must change when only the implementation changes is reaching past the interface.

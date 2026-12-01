# Context Workflow Example

> **How to use this example:** Read this to see how to choose context for a task and resume an approved plan. The facts and approvals are hypothetical. Update the example when the illustrated protocol changes.

## Follow the Context

1. Start with [AGENTS.md](AGENTS.md). For a handoff, open [.context/STATUS.md](.context/STATUS.md) and follow its link to the active work.
2. The [feature plan](.context/FEATURE-VALIDATION.md) records the validation path in its first checkpoint. Resume with missing-field handling, the first unfinished step in the approved scope.
3. Consult [ARCHITECTURE.md](.context/ARCHITECTURE.md) if the change touches submission boundaries. Use the [context README](.context/README.md) when you need the index, configuration, or maintenance rules.

The feature is deliberately pending. Approval does not prove implementation, and checked
design recommendations do not prove that a particular architecture exists.

## Continue and Close the Work

After verified progress, update the feature checkpoints and replace STATUS.md's next action.
Keep routine steps in that feature; create a TASK only if independent handoff context is useful.
When both acceptance outcomes pass, mark the feature completed and promote any durable
design conclusions into ARCHITECTURE.md. Archive or remove the inactive plan, repair the
context index and status links, and record a milestone only if a lasting outcome warrants it.

Design patterns are disabled here to demonstrate a local preference. The optional branch
workflow is enabled with dev and main; this documentation does not establish actual branches
or pipelines. The starter packages enable all six design recommendations and the workflow.

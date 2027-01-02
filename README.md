# GeeAgentBusinessLogicImpl

[ProjectGee.com](https://projectgee.com/) · [How Gee works](https://projectgee.com/rights/how-it-works) · [Technical documentation](https://github.com/Project-Gee-MH-Advocacy/GeeTechnicalDocumentation#readme)

[GeeBackendService](https://github.com/Project-Gee-MH-Advocacy/GeeBackendService) · [Agent guide](https://github.com/Project-Gee-MH-Advocacy/GeeBackendService/tree/main/agent) · [Java entry point](src/main/java/com/projectgee/businesslogic/GeeAgentBusinessLogicImpl.java)

The Java 21 DEV agent uses this library to turn a confirmed selection into a checked answer.
Only `READY` carries a draft and its evidence. Every other outcome leaves the caller with no answer text.
The backend owns the Lambda event, worker pool, cancellation signal and metrics delivery.

[Run locally](#run-the-package-by-itself) · [Follow a decision](#how-a-decision-is-made) · [Change a rule](#change-and-verify-a-rule)

## Run the package by itself

> **Local verification** · GitHub Actions is paused. Run the tests from this repository’s root
> with JDK 21, Bash, Git, tar, jq and either sha256sum or shasum.

```bash
bash scripts/test.sh
```

Expect `GeeAgentBusinessLogicImpl checks passed`. The [test runner](scripts/test.sh) compiles the Java
files in this checkout, including local edits. It takes the RPC schemas, build tools, prompt hashes and
[dependency pins](https://github.com/Project-Gee-MH-Advocacy/GeeBackendService/blob/a6fa4f4890051245652d3d9b313a70ca497e5d08/agent/sources.lock)
from a fixed public backend revision. It excludes that revision's business logic and Lambda handler.
The tests use fictional passages and simulated model calls. The temporary JARs are removed on exit.

With the four dependencies listed below beside this checkout, run `GEE_SOURCES="$(cd .. && pwd)" bash scripts/test.sh`.
If Git cannot find a revision, check the history in the named clone. The standalone test reads
its own [backend revision](scripts/test.sh). The backend build reads a separate
[business logic pin](https://github.com/Project-Gee-MH-Advocacy/GeeBackendService/blob/main/agent/sources.lock).

For offline tests, set `GEE_SOURCES` to an absolute directory with Git clones of GeeBackendService,
GeeAgentOrchestrator, GeeAgentFactChecker and GeeLargeLanguageModelPrompts. Each clone must contain
the pinned commit. Otherwise the runner fetches the public inputs from GitHub.
Run `java test/scripts/ScriptsTestShTest.java` to check the launcher and its failure paths.

## How a decision is made

```mermaid
flowchart TD
    accTitle: Verify a selected answer
    accDescr: The DEV handler passes a selection. Current evidence, review and the Fact Checker must all agree before text can return.
    A["Backend selection"] --> B{"Current evidence?"}
    B -->|Yes| P["Select pinned prompts"]
    P --> R{"Generation request passes v1?"}
    R -->|Yes| C["Draft once"]
    R -->|No| H
    C --> D{"Valid citations?"}
    D -->|Yes| E["Review cited originals"]
    E --> V{"Review and audit pass v1?"}
    V -->|No| H
    V -->|Yes| F{"Fact Checker accepts and time remains?"}
    F -->|Yes| G["Return READY with evidence"]
    B -->|No| H["Return outcome only"]
    D -->|No| H
    F -->|No| H
    G --> caller["DEV handler"]
    H --> caller
```

Create `GeeAgentBusinessLogicImpl` with a caller-owned bounded executor and one total duration.
Call `run(selection, sources, cancelled, observer)` with a confirmed selection, trusted topic labels,
catalogue, separate [draft and review callbacks](src/main/java/com/projectgee/businesslogic/AnswerModel.java),
a cancellation signal and an event observer. Keep both signals nonblocking. Only the caller closes the executor.

The model callbacks receive the remaining budget. A review sees only cited originals. The Fact Checker verifies
the draft against the full evidence for the selected edition. Keep prompts, passages and drafts out of logs.

**Trace the map example** in `BusinessLogicTest` using the test link below.
The passage says printed maps are available at the welcome desk. The same reviewer approves both drafts.

- Repeating the passage gives `STARTED` then `READY`, with an accepted verdict.
- Promising delivery by post gives `STARTED` then `UNAVAILABLE`. Both draft and verdict are absent.

## Change and verify a rule

For a citation change, edit [DraftGenerator](src/main/java/com/projectgee/businesslogic/DraftGenerator.java)
and add a synthetic case in [BusinessLogicTest](src/test/java/com/projectgee/businesslogic/BusinessLogicTest.java).
Run the isolated tests. Once the change lands, update the GeeAgentBusinessLogicImpl commit in the
[backend source lock](https://github.com/Project-Gee-MH-Advocacy/GeeBackendService/blob/main/agent/sources.lock).
Run `bash agent/scripts/test-build.sh` from the backend root. This checks the exact revision with the
Lambda adapter, verifies repeatable builds and tests recovery from a bad prompt checksum.

If a change fails, restore the last reviewed pin and rebuild. Report only the failing check,
revision and fictional scenario. Keep model inputs, drafts and patient data out of reports.

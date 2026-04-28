---
name: al-testing-principles
description: Applies Business Central AL automated testing standards for test codeunits, isolation, positive and negative coverage, and UI handler usage. Use when writing or reviewing AL tests, test codeunits, AssertError paths, handler methods, or Test Explorer execution.
---

# AL Testing Principles

Use this skill whenever creating or reviewing AL tests.

Primary source for this project: `Test App/testing.md`.

## Core rules

1. Keep tests in the test app, separate from production app code.
2. Use test codeunits (`Subtype = Test`) and `[Test]` methods.
3. Follow Arrange -> Act -> Assert in every test method.
4. Cover both:
   - positive paths (success outcomes and state changes)
   - negative paths (`asserterror`, error text validation, invariant checks)
5. Keep tests deterministic and rerunnable:
   - initialize fixture state per test
   - avoid shared mutable state between tests
   - no manual user interaction
6. Prefer fast tests and focused assertions.
7. Use handlers (`[HandlerFunctions(...)]`) when UI calls are expected.
8. Only use `AssertError` in tests, never in production code.

## Test codeunit baseline

Use this baseline structure unless the repository already defines a stricter standard:

```al
codeunit 52xxx "Feature Tests"
{
    Subtype = Test;
    TestIsolation = Function;

    [Test]
    procedure ScenarioName()
    begin
        // Arrange
        Initialize();

        // Act
        // Call business logic under test

        // Assert
        // Validate return values, DB state, and side effects
    end;

    local procedure Initialize()
    begin
        // Reset only the records needed by this codeunit
    end;
}
```

## Negative test pattern

Use this pattern for expected failures:

```al
[Test]
procedure ScenarioFailsWithExpectedError()
begin
    Initialize();

    asserterror SomeProcedureThatMustFail();
    if GetLastErrorText() = '' then
        Error('Expected an error message.');
end;
```

When the error message is stable and important, assert on full text or a stable substring.

## Assert library pattern

Prefer `Codeunit Assert` for readable, consistent assertions.

```al
var
    Assert: Codeunit Assert;
begin
    Assert.AreEqual(ExpectedValue, ActualValue, 'Expected and actual values differ.');
    Assert.IsTrue(SomeCondition, 'Expected condition to be true.');
end;
```

Use `Error(...)` only when:

- the assertion library is unavailable in the target environment
- or you need a one-off failure with dynamic formatting

If assertion dependencies are missing, add the required test framework dependency before converting all tests.

## HTTP mocking playbook (Business Central)

Use this decision flow for HTTP-dependent code:

1. **Code already has seam/injection/event hooks for HTTP**
   - Implement mock/stub via that seam.
   - Cover success, transport failure, non-success status, invalid JSON, and missing keys.
2. **Code creates `HttpClient` inline with no seam**
   - Do not write flaky network tests.
   - First add a seam in production code (interface/event/wrapper codeunit).
   - Then implement deterministic tests against the seam.

For this repository, `Whatsapp Service` currently uses inline `HttpClient` calls; add a seam before full HTTP unit tests.

## HTTP test matrix template

When adding tests for a HTTP method (for example send/upload/get templates), include at minimum:

- `Happy`: 2xx + valid JSON payload
- `Failure`: transport false / request exception path
- `Failure`: non-success HTTP status
- `Failure`: malformed JSON
- `Edge`: valid JSON missing expected key(s)
- `Edge`: empty but valid array/object payload

Assert on:

- returned boolean/result flags
- parsed output values
- error text population
- no unintended table mutations on failure paths

## UI handling rule

If the tested code triggers UI (`Message`, `Confirm`, modal pages, reports), add handler methods and declare them in `[HandlerFunctions(...)]`.  
Every listed handler must be invoked by the test.

## Review checklist

- Is the test isolated and rerunnable?
- Is setup explicit and minimal?
- Is there a clear Act step?
- Are assertions specific (not vague pass conditions)?
- Is there a matching negative test for important guardrails?
- Are UI interactions handled for unattended execution?

## Test Explorer usage

When running from VS Code Test Explorer:

- Prefer `Publish & Run` for changed dependencies.
- Use `Run & Debug` for failing tests under investigation.
- Use `Coverage (Procedure)` when confirming touched procedures.

## Project reference

- Canonical reference for this workspace: [Business Central testing notes](../../../Test%20App/testing.md)

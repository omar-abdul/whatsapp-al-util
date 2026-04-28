---
layout: Conceptual
title: Testing the application overview - Business Central | Microsoft Learn
canonicalUrl: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-testing-application
feedback_system: Standard
feedback_product_url: https://experience.dynamics.com/ideas/categories/?forum=e288ef32-82ed-e611-8101-5065f38b21f1&forumName=Dynamics%20365%20Business%20Central
ms.author: solsen
ms.reviewer: solsen
uhfHeaderId: MSDocsHeader-Dynamics365-BusinessCentral
search.app:
- businesscentral
- businesscentral-docs
search.audienceType: admin, developer
breadcrumb_path: /dynamics365/business-central/dev-itpro/breadcrumb/toc.json
ms.service: dynamics-365-business-central
recommendations: true
author: jswymer
description: Learn about how to use automated tests in Business Central
ms.date: 2025-09-30T00:00:00.0000000Z
ms.topic: overview
locale: en-us
document_id: 16006b91-0fe8-3a65-b363-e9a4b512d0e8
document_version_independent_id: 50629e08-db89-77a0-218c-50ee83f1e33b
updated_at: 2026-04-01T13:03:00.0000000Z
original_content_git_url: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/live/dev-itpro/developer/devenv-testing-application.md
gitcommit: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/f88634f61d6d534a591135c9ef8fd09258917fac/dev-itpro/developer/devenv-testing-application.md
git_commit_id: f88634f61d6d534a591135c9ef8fd09258917fac
site_name: Docs
depot_name: NAV.dev-itpro
page_type: conceptual
toc_rel: ../toc.json
pdf_url_template: https://learn.microsoft.com/pdfstore/en-us/NAV.dev-itpro/{branchName}{pdfName}
feedback_help_link_type: ''
feedback_help_link_url: ''
word_count: 1559
asset_id: developer/devenv-testing-application
moniker_range_name: 
monikers: []
item_type: Content
source_path: dev-itpro/developer/devenv-testing-application.md
cmProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/0160afd6-d1cc-4233-b94c-d06c3230d644
spProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/92494c58-7e81-4229-ae85-bb895913ffe3
platformId: ee2bcf15-1f37-cb47-52a0-ca8262539a33
---

# Testing the application overview - Business Central | Microsoft Learn

Before you release your Business Central application, you should test its functionality to ensure it works as expected. Testing is an iterative process. It's important and helpful to create repeatable tests that can be automated. This article describes the features in Business Central to help you test the business logic in your application and provides best practices for testing.

For a walkthrough concerning advanced extension testing, see [Testing the Advanced Extension Sample](devenv-extension-advanced-example-test).

Business Central includes the features that are listed below to help you test your application.

## Environment testing support and limitations

The extent to which you can run automated tests depend on your Business Central solution type and environment. The following table gives an overview.

| Business Central solution | Environment | Testing allowed | More details |
| --- | --- | --- | --- |
| Online | Production |  | Running tests isn't allowed because it might have an adverse effect on your business. Testing can incidentally invoke external systems, like CDS, PayPal, and web hook subscriptions. Invoking these systems might slow down the solution for other users or cause data corruption. |
|  | Sandbox | ![check mark for feature.](media/check.png) | You can use a sandbox environment to run tests manually to verify functionality on an environment. Running a large number of tests or tests that take a long time (more than 15 minutes per test method) isn't allowed. It's recommended that you don't run tests more than one or two hours a day. |
| On-premises | Production | ![check mark for feature.](media/check.png) | For Business Central on-premises, running automated tests is only possible with a Partner license or a license that includes the Application Builder module.You can disable the ability to run tests by turning off **Enable Test Automation** (TestAutomationEnabled) on the Business Central Server instance. Learn more in [Configuring Business Central Server - General Settings](../administration/configure-server-instance#Development). |
|  | Container-based development environment | ![check mark for feature.](media/check.png) | This setup should be the default environment for running large number of tests or setting up CI/CD gates. Learn more in [Running a Container-Based Development Environment](devenv-running-container-development) or [Running Tests In Containers](https://freddysblog.com/2019/10/22/running-tests-in-containers-2). |

## Test codeunits and Test methods

You write tests as AL code in methods of codeunits that are configured to be *test codeunits*. Test codeunits have the [SubType property](properties/devenv-subtype-codeunit-property) set to **Test**. There are three types of methods that you can add in a test codeunit: test, handler, and normal. Each method type is used for a specific purpose and behaves differently. When a test codeunit runs, it executes the **OnRun** trigger, and then executes each test method in the codeunit. The outcome of a test method is either SUCCESS or FAILURE.

This pattern doesn't apply to test isolation and isn't recommended as a method for running tests.

Learn more in [Test codeunits and test methods](devenv-test-codeunits-and-test-methods).

## Test runner codeunits

You use test runner codeunits to manage the execution of test codeunits and to integrate with other test management, execution, and reporting frameworks. By integrating with a test management framework, you can automate your tests and enable them to run unattended.

Test runner codeunits are codeunits that have the [SubType Property](properties/devenv-subtype-codeunit-property) set to **TestRunner**.

Test runner codeunits include the following triggers:

- [OnRun trigger](triggers-auto/codeunit/devenv-onrun-codeunit-trigger)
- [OnBeforeTestRun trigger](triggers-auto/codeunit/devenv-onbeforetestrun-codeunit-trigger)
- [OnAfterTestRun trigger](triggers-auto/codeunit/devenv-onaftertestrun-codeunit-trigger)

In the **OnRun** trigger, you enter the code to run the codeunits. It runs when you execute the codeunit and before the test methods run. You can use the **OnBeforeTestRun** and the **OnAfterTestRun** triggers to do preprocessing and postprocessing, such as initialization or logging test results.

Learn more about test runner codeunits in [Test runner codeunits](devenv-testrunner-codeunits).

Tip

You can reuse test runners from [Test Runner](https://github.com/microsoft/BCApps/tree/main/src/Tools/Test%20Framework/Test%20Runner) in the BCApps repository. You can also use the repo to request for the new functionality or even contribute it yourself.

## Test pages

Test pages mimic actual application pages but don't present any UI on a client computer. Test pages let you test the code on a page by using AL to simulate user interaction with the page.

There are two types of test pages:

- TestPage, which is a regular page and can be of any kind. It includes page parts and subpages as well.
- TestRequestPage, which represents the request page on a report.

You access the page's fields and properties or a field by using the dot notation. You can open and close test pages, do actions on the test page, and navigate around the test page by using AL methods. Learn more in [Test pages](devenv-testing-pages).

## UI handlers

To create tests that can be automated, you must handle cases when user interaction is requested by the code that's being tested. UI handlers run instead of the requested UI. UI handlers provide the same exit state as the UI. For example, a method that has the [ConfirmHandler Attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-confirmhandler-attribute) set, handles [Confirm Method](methods-auto/dialog/dialog-confirm-method) calls. If code that's being tested calls the [Confirm Method](methods-auto/dialog/dialog-confirm-method), then the **ConfirmHandler** method is called instead of the [Confirm Method](methods-auto/dialog/dialog-confirm-method). You can write code in the **ConfirmHandler** method to verify that the expected question is displayed by the [Confirm Method](methods-auto/dialog/dialog-confirm-method). You can also write AL code to return the relevant reply.

For each page and report that you want to handle, you need to create a specific handler for the page and a specific report handler for the report.

If you run a test codeunit from a test runner codeunit, then any unhandled UI in the test methods of the test codeunit causes a failure of the test. If you don't run the test codeunit from a test runner codeunit, then any unhandled UI is displayed as it typically would.

Learn more in [Create Handler methods](devenv-creating-handler-methods).

## ASSERTERROR Keyword

You use `AssertError` statements in test methods to test how your application behaves under failing conditions. These statements are called positive and negative tests. The `AssertError` keyword specifies that an error is expected at run time in the statement that follows the `AssertError` keyword.

If a simple or compound statement that follows the `AssertError` keyword causes an error, then execution successfully continues to the next statement in the test method. You can get the error text of the statement by using the [GETLASTERRORTEXT Method](methods-auto/system/system-getlasterrortext--method).

If a statement that follows the `AssertError` keyword doesn't cause an error, then the `AssertError` statement causes the following error and the test method that's running produces a FAILURE result.

Important

Use ASSERTERROR in a test code only. It isn't allowed or supported in the production code.

### Example

To create a test method to test the result of a failure of a CheckDate method that you've defined, you can use the following code. This example requires that you create a method called CheckDate. This method checks whether the date is valid for the customized application. You also create the following text constant, *Date* variable InvalidDate, and *Text* variable InvalidDateErrorMessage.

```AL
InvalidDate := 010184D;
InvalidDateErrorMessage := 'The date is outside the valid date range.';
ASSERTERROR CheckDate(InvalidDate);
if GETLASTERRORTEXT <> InvalidDateErrorMessage then
  ERROR('Unexpected error: %1', GETLASTERRORTEXT);
```

## Testing best practices

We recommend the following best practices for designing your application tests:

- Test code should be kept separate from the code that's being tested. That way, you can release the tested code to a production environment without releasing the test code.
- Test code should determine that the code works as intended both under successful and failing conditions. These tests are called positive and negative tests. The positive tests validate that the code being tested works as intended under successful conditions. The negative tests validate that the code being tested work as intended under failing conditions.

    1. In positive tests, the test method should validate the results of application calls, such as return values, state changes, or database transactions.
    2. In negative tests, the test method should validate that the intended errors occur, error messages are presented, and data has the expected values.
- Automated tests shouldn't require user intervention.
- Tests should leave the system in the same well-known state as when the test started. This way, you can rerun the test or run other tests in any order and always start from the same state.
- Test execution and reporting should be fast and able to integrate with the test management system. This way, the tests can be used as check-in tests or other build verification tests. These other tests typically run on unattended servers.
- Create test methods that follow the same pattern:

    1. Initialize and set up the conditions for the test.
    2. Invoke the business logic that you want to test.
    3. Validate that the business logic worked as expected.

- Only use hardcoded values in tests when you really need it. For all other data, consider using random data.

    For example, you want to test the `Ext. Doc. No. Mandatory` field in the `Purchases & Payables Setup` table. To do this, you need to create and post typical purchase invoice. The typical purchase invoice line specifies an amount. For most tests, it doesn't matter exactly what amount. For inspiration, see the use of the **GenerateRandomCode** method in the tests that are included in the **TestToolkit** folder on the Business Central product media. Learn more in [Random test data](devenv-random-test-data).

    Tip

    Use the [Any library](https://github.com/microsoft/BCApps/tree/main/src/Tools/Test%20Framework/Test%20Libraries/Any) in the BCApps repository to generate pseudo-random values during test set-up. This module generates the same set of numbers, allowing you to reproduce test failures.
- Tests should be readable and fast to execute. We recommend that test codeunits run under 2 minutes, and that you don't add more than 100 test methods to the codeunit.

## Related information

[Test pages](devenv-testing-pages)

[Create Handler Methods](devenv-creating-handler-methods)[Test Codeunits and Test Methods](devenv-test-codeunits-and-test-methods)[Application Testing Example: Testing Purchase Invoice Discounts](devenv-test-application-example-purchase-invoice-discounts)[Random Test Data](devenv-random-test-data)[Testing the Advanced Extension Sample](devenv-extension-advanced-example-test)[Run AL tests in Visual Studio Code](devenv-test-explorer-vscode)

---
layout: Conceptual
title: Run AL Tests in Visual Studio Code - Business Central | Microsoft Learn
canonicalUrl: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-test-explorer-vscode
feedback_system: Standard
feedback_product_url: https://experience.dynamics.com/ideas/categories/?forum=e288ef32-82ed-e611-8101-5065f38b21f1&forumName=Dynamics%20365%20Business%20Central
ms.author: solsen
ms.reviewer: solsen
uhfHeaderId: MSDocsHeader-Dynamics365-BusinessCentral
search.app:
- businesscentral
- businesscentral-docs
search.audienceType: admin, developer
breadcrumb_path: /dynamics365/business-central/dev-itpro/breadcrumb/toc.json
ms.service: dynamics-365-business-central
recommendations: true
author: SusanneWindfeldPedersen
description: Learn how to use the Test Explorer in Visual Studio Code to discover and run AL tests for Business Central directly from the IDE.
ms.date: 2026-03-05T00:00:00.0000000Z
ms.topic: how-to
locale: en-us
document_id: 385fc107-ddde-f322-7074-25a5b5762595
document_version_independent_id: 385fc107-ddde-f322-7074-25a5b5762595
updated_at: 2026-04-01T13:03:00.0000000Z
original_content_git_url: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/live/dev-itpro/developer/devenv-test-explorer-vscode.md
gitcommit: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/307187ee469141c32cf0eff172006960ea515710/dev-itpro/developer/devenv-test-explorer-vscode.md
git_commit_id: 307187ee469141c32cf0eff172006960ea515710
site_name: Docs
depot_name: NAV.dev-itpro
page_type: conceptual
toc_rel: ../toc.json
pdf_url_template: https://learn.microsoft.com/pdfstore/en-us/NAV.dev-itpro/{branchName}{pdfName}
feedback_help_link_type: ''
feedback_help_link_url: ''
word_count: 494
asset_id: developer/devenv-test-explorer-vscode
moniker_range_name: 
monikers: []
item_type: Content
source_path: dev-itpro/developer/devenv-test-explorer-vscode.md
cmProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/911a44a7-2f6c-477c-810f-dc8b7d425cce
- https://authoring-docs-microsoft.poolparty.biz/devrel/0160afd6-d1cc-4233-b94c-d06c3230d644
spProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/14f2b9d5-6f06-45a8-ac5f-313eaa351153
- https://authoring-docs-microsoft.poolparty.biz/devrel/92494c58-7e81-4229-ae85-bb895913ffe3
platformId: 798cb83e-82f6-1a83-4c8d-0658aa7aa1c0
---

# Run AL Tests in Visual Studio Code - Business Central | Microsoft Learn

> 
> **APPLIES TO:** Business Central 2026 release wave 1 and later

You can use the built-in *Test Explorer* in Visual Studio Code to discover and run AL tests in your workspace. This feature lets you run tests directly from the IDE instead of using an external test runner or the Business Central web client.

## Prerequisites

Before you run tests from Visual Studio Code, make sure you meet the following requirements:

- Business Central version 28.0 or newer (2026 release wave 1).
- The AL Language extension for Visual Studio Code is installed.

## Discover and run tests

The Test Explorer automatically detects test codeunits and test methods in the active workspace.

1. Open the **Test Explorer** view in Visual Studio Code. Learn more about the Test Explorer in [Testing in Visual Studio Code](https://code.visualstudio.com/docs/debugtest/testing).
2. Verify that your test codeunits appear in the test list. Only tests in the active workspace are added to the Test Explorer. Tests are sorted first by their owning app, then by the codeunit that declares them, and finally the test procedures themselves.
3. Select the test you want to run, and then choose the **Run** button. Learn more in the Test run profiles section.
4. Review the test execution progress and results in the **Test Results** panel.

## Test run profiles

We support the following run profiles:

| **Profile name** | **Description** |
| --- | --- |
| Publish & Run | Publishes the test project and any of its dependencies (if they have changed) before running the selected tests. This is the default run profile. |
| Run | Runs the selected tests without prepublishing the project. |
| Run & Debug | Publishes the test project and starts a run with the debugger attached. |
| Coverage (Procedure) | Runs the selected tests and collects procedure-level code coverage. Learn more in the View code coverage information section. |

## View code coverage information

When the Coverage (Procedure) run profile is selected, the test run keeps track of the procedures and triggers that are invoked by each test. This information is then surfaced as a new CodeLens on the relevant procedures and triggers.

![Test run CodeLens showing coverage information](media/test-running-codelens.png)

Clicking on this new CodeLens will execute the tests that had covered the procedure or trigger. This is useful when making changes to quickly run the most relevant tests.

## Test execution

Tests run from Visual Studio Code don't execute under an AL [test runner codeunit](devenv-testrunner-codeunits). This has a few implications.

1. Running AI tests isn't supported.
2. Any tests that rely on events published in a test runner for test setup or teardown might not work.
3. Isolation level is determined by the [RequiredTestIsolation](properties/devenv-requiredtestisolation-property) property set on the test codeunit. If this property isn't set, we default to Codeunit level isolation.

## Supported environments

Running tests from Visual Studio Code is supported on Business Central version 28.0 and newer on the following environments:

- Online sandbox environments.
- Local (on-premises) server installations.

Note

Running tests on production environments isn't supported because it might affect business operations. Learn more in [Testing the application overview](devenv-testing-application).

## Related information

[Testing the application overview](devenv-testing-application)[Create test codeunits and test methods](devenv-test-codeunits-and-test-methods)[Testing in Visual Studio Code](https://code.visualstudio.com/docs/debugtest/testing)


---
layout: Conceptual
title: Run AL Tests in Visual Studio Code - Business Central | Microsoft Learn
canonicalUrl: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-test-explorer-vscode
feedback_system: Standard
feedback_product_url: https://experience.dynamics.com/ideas/categories/?forum=e288ef32-82ed-e611-8101-5065f38b21f1&forumName=Dynamics%20365%20Business%20Central
ms.author: solsen
ms.reviewer: solsen
uhfHeaderId: MSDocsHeader-Dynamics365-BusinessCentral
search.app:
- businesscentral
- businesscentral-docs
search.audienceType: admin, developer
breadcrumb_path: /dynamics365/business-central/dev-itpro/breadcrumb/toc.json
ms.service: dynamics-365-business-central
recommendations: true
author: SusanneWindfeldPedersen
description: Learn how to use the Test Explorer in Visual Studio Code to discover and run AL tests for Business Central directly from the IDE.
ms.date: 2026-03-05T00:00:00.0000000Z
ms.topic: how-to
locale: en-us
document_id: 385fc107-ddde-f322-7074-25a5b5762595
document_version_independent_id: 385fc107-ddde-f322-7074-25a5b5762595
updated_at: 2026-04-01T13:03:00.0000000Z
original_content_git_url: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/live/dev-itpro/developer/devenv-test-explorer-vscode.md
gitcommit: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/307187ee469141c32cf0eff172006960ea515710/dev-itpro/developer/devenv-test-explorer-vscode.md
git_commit_id: 307187ee469141c32cf0eff172006960ea515710
site_name: Docs
depot_name: NAV.dev-itpro
page_type: conceptual
toc_rel: ../toc.json
pdf_url_template: https://learn.microsoft.com/pdfstore/en-us/NAV.dev-itpro/{branchName}{pdfName}
feedback_help_link_type: ''
feedback_help_link_url: ''
word_count: 494
asset_id: developer/devenv-test-explorer-vscode
moniker_range_name: 
monikers: []
item_type: Content
source_path: dev-itpro/developer/devenv-test-explorer-vscode.md
cmProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/911a44a7-2f6c-477c-810f-dc8b7d425cce
- https://authoring-docs-microsoft.poolparty.biz/devrel/0160afd6-d1cc-4233-b94c-d06c3230d644
spProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/14f2b9d5-6f06-45a8-ac5f-313eaa351153
- https://authoring-docs-microsoft.poolparty.biz/devrel/92494c58-7e81-4229-ae85-bb895913ffe3
platformId: 798cb83e-82f6-1a83-4c8d-0658aa7aa1c0
---

# Run AL Tests in Visual Studio Code - Business Central | Microsoft Learn

> 
> **APPLIES TO:** Business Central 2026 release wave 1 and later

You can use the built-in *Test Explorer* in Visual Studio Code to discover and run AL tests in your workspace. This feature lets you run tests directly from the IDE instead of using an external test runner or the Business Central web client.

## Prerequisites

Before you run tests from Visual Studio Code, make sure you meet the following requirements:

- Business Central version 28.0 or newer (2026 release wave 1).
- The AL Language extension for Visual Studio Code is installed.

## Discover and run tests

The Test Explorer automatically detects test codeunits and test methods in the active workspace.

1. Open the **Test Explorer** view in Visual Studio Code. Learn more about the Test Explorer in [Testing in Visual Studio Code](https://code.visualstudio.com/docs/debugtest/testing).
2. Verify that your test codeunits appear in the test list. Only tests in the active workspace are added to the Test Explorer. Tests are sorted first by their owning app, then by the codeunit that declares them, and finally the test procedures themselves.
3. Select the test you want to run, and then choose the **Run** button. Learn more in the Test run profiles section.
4. Review the test execution progress and results in the **Test Results** panel.

## Test run profiles

We support the following run profiles:

| **Profile name** | **Description** |
| --- | --- |
| Publish & Run | Publishes the test project and any of its dependencies (if they have changed) before running the selected tests. This is the default run profile. |
| Run | Runs the selected tests without prepublishing the project. |
| Run & Debug | Publishes the test project and starts a run with the debugger attached. |
| Coverage (Procedure) | Runs the selected tests and collects procedure-level code coverage. Learn more in the View code coverage information section. |

## View code coverage information

When the Coverage (Procedure) run profile is selected, the test run keeps track of the procedures and triggers that are invoked by each test. This information is then surfaced as a new CodeLens on the relevant procedures and triggers.

![Test run CodeLens showing coverage information](media/test-running-codelens.png)

Clicking on this new CodeLens will execute the tests that had covered the procedure or trigger. This is useful when making changes to quickly run the most relevant tests.

## Test execution

Tests run from Visual Studio Code don't execute under an AL [test runner codeunit](devenv-testrunner-codeunits). This has a few implications.

1. Running AI tests isn't supported.
2. Any tests that rely on events published in a test runner for test setup or teardown might not work.
3. Isolation level is determined by the [RequiredTestIsolation](properties/devenv-requiredtestisolation-property) property set on the test codeunit. If this property isn't set, we default to Codeunit level isolation.

## Supported environments

Running tests from Visual Studio Code is supported on Business Central version 28.0 and newer on the following environments:

- Online sandbox environments.
- Local (on-premises) server installations.

Note

Running tests on production environments isn't supported because it might affect business operations. Learn more in [Testing the application overview](devenv-testing-application).

## Related information

[Testing the application overview](devenv-testing-application)[Create test codeunits and test methods](devenv-test-codeunits-and-test-methods)[Testing in Visual Studio Code](https://code.visualstudio.com/docs/debugtest/testing)
---
layout: Conceptual
title: Create handler methods - Business Central | Microsoft Learn
canonicalUrl: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-creating-handler-methods
feedback_system: Standard
feedback_product_url: https://experience.dynamics.com/ideas/categories/?forum=e288ef32-82ed-e611-8101-5065f38b21f1&forumName=Dynamics%20365%20Business%20Central
ms.author: solsen
ms.reviewer: solsen
uhfHeaderId: MSDocsHeader-Dynamics365-BusinessCentral
search.app:
- businesscentral
- businesscentral-docs
search.audienceType: admin, developer
breadcrumb_path: /dynamics365/business-central/dev-itpro/breadcrumb/toc.json
ms.service: dynamics-365-business-central
recommendations: true
author: blrobl
description: Create test codeunits, test methods, and test pages to test your application. To automate tests, create special handler methods for UI interactions.
ms.date: 2025-01-08T00:00:00.0000000Z
ms.topic: how-to
locale: en-us
document_id: 941d8e77-be5a-ba5f-8e97-1099abfafbb8
document_version_independent_id: eab11fdf-d298-57e1-bd5c-802ea715d669
updated_at: 2025-05-07T13:00:00.0000000Z
original_content_git_url: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/live/dev-itpro/developer/devenv-creating-handler-methods.md
gitcommit: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/a55572d8fb9bed23263f20a06f4562a21591e6cc/dev-itpro/developer/devenv-creating-handler-methods.md
git_commit_id: a55572d8fb9bed23263f20a06f4562a21591e6cc
site_name: Docs
depot_name: NAV.dev-itpro
page_type: conceptual
toc_rel: toc.json
pdf_url_template: https://learn.microsoft.com/pdfstore/en-us/NAV.dev-itpro/{branchName}{pdfName}
feedback_help_link_type: ''
feedback_help_link_url: ''
word_count: 573
asset_id: developer/devenv-creating-handler-methods
moniker_range_name: 
monikers: []
item_type: Content
source_path: dev-itpro/developer/devenv-creating-handler-methods.md
cmProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/540ac133-a371-4dbb-8f94-28d6cc77a70b
spProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/60bfc045-f127-4841-9d00-ea35495a5800
platformId: f974cf32-48f4-0051-68cb-2f1950a66b88
---

# Create handler methods - Business Central | Microsoft Learn

You can create test codeunits, test methods, and test pages to test your application. We recommend that you create tests that can be automated. To create automated tests, you must write code to handle all UI interactions so that the tests don't require user interaction when they're running. To do this, you create special handler methods.

You can use the following handler methods:

| Method type | Purpose | Signature |
| --- | --- | --- |
| [MessageHandler](attributes/devenv-messagehandler-attribute) | Handles **Message** statements. | &lt;*Function name*&gt;(&lt;*Message*&gt;: Text[1024]) |
| [ConfirmHandler](attributes/devenv-confirmhandler-attribute) | Handles **Confirm** statements. | &lt;*Function name*&gt;(&lt;*Question*&gt;: Text[1024]; var &lt;*Reply*&gt;: Boolean) |
| [StrMenuHandler](attributes/devenv-strmenuhandler-attribute) | Handles **StrMenu** statements. | &lt;*Function name*&gt;(&lt;*Options*: Text[1024]; var &lt;*Choice*&gt;: Integer; &lt;Instruction&gt;: Text[1024]) |
| [PageHandler](attributes/devenv-pagehandler-attribute) | Handles specific pages that aren't run modally. | &lt;*Function name*&gt;(var &lt;Page&gt;: Page &lt;*page id*&gt;) &lt;*Function name*&gt;(var &lt;Page&gt;: TestPage &lt;*testpage id*&gt;) |
| [ModalPageHandler](attributes/devenv-modalpagehandler-attribute) | Handles specific pages that are run modally. | &lt;*Function name*&gt;(var &lt;Page&gt;: Page &lt;*page id*&gt;; var &lt;Response&gt;: Action) &lt;*Function name*&gt;(var &lt;Page&gt;: Page &lt;*testpage id*&gt;) |
| [ReportHandler](attributes/devenv-reporthandler-attribute) | Handles specific reports. If you create a **ReportHandler** method, then that method replaces all code for running the report, including the request page, and a **RequestPageHandler** isn't called. Only create a **RequestPageHandler** if you aren't using a ReportHandler. | &lt;*Function name*&gt;(var &lt;Report&gt;: Report &lt;*report id*&gt;) |
| [FilterPageHandler](attributes/devenv-filterpagehandler-attribute) | Handles a specific filter page. The FilterPageHandler tests the UI that is generated by a [FilterPageBuilder Data Type](methods-auto/filterpagebuilder/filterpagebuilder-data-type). | &lt;*Function name*&gt;(var &lt;Record1&gt;: RecordRef)[, var &lt;Record2&gt;: RecordRef] [, ...]): Boolean |
| [RequestPageHandler](attributes/devenv-requestpagehandler-attribute) | Handles the request page of a specific report. | &lt;*Function name*&gt;(var &lt;RequestPage&gt;: TestRequestPage) |
| [HyperlinkHandler](attributes/devenv-hyperlinkhandler-attribute) | Handles specific hyperlinks. | &lt;*Function name*&gt;(&lt;Hyperlink&gt;: Text[1024]) |
| [SendNotificationHandler](attributes/devenv-sendnotificationhandler-attribute) | Handles **Send** statements. | &lt;*Function name*&gt;(&lt;*TheNotification*&gt;: Notification): Boolean |
| [RecallNotificationHandler](attributes/devenv-recallnotificationhandler-attribute) | Handles **Recall** statements. | &lt;*Function name*&gt;(&lt;*TheNotification*&gt;: Notification): Boolean |
| [SessionSettingsHandler](attributes/devenv-sessionsettingshandler-attribute) | Handles **RequestSessionUpdate** statements. | &lt;*Function name*&gt;(var &lt;*SessionSettings*&gt;: SessionSettings): Boolean |

## How to create a handler method

To create a handler method, you set one of the handler attributes on a method. You must use the method signature specified for the handler attribute that you're using, as illustrated in this code example.

```AL
[MessageHandler]
procedure MessageHandler(Message: Text[1024])
begin
    Assert.IsTrue(StrPos(Message, MSG_HAS_BEEN_CREATED) > 0, Message);
end;
```

The parameters of the methods that are being handled are passed as parameters to the handler methods. For example, when **Message** is called in a test method, the parameter of the **Message** method is passed as the parameter of the **MessageHandler** method. For page and report handlers, the page, report, or request page is passed as the parameter of the **PageHandler**, **ModalPageHandler**, **ReportHandler**, or **RequestPageHandler**.

You can call handler methods from methods that have the [Test attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-test-attribute) and then specify the handler methods that it uses in the [HandlerFunctions attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-handlerfunctions-attribute). The code inside the test method should simulate that the UI was raised and some values entered or some actions were taken. You can specify more than one handler method by separating the handler method names with a comma.

Note

Every handler method that you enter in the [HandlerFunctions attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-handlerfunctions-attribute) of a test method must be called at least one time in the test method. If you run a test method that has a handler method listed that isn't called, then the test fails.

The following example shows a test method that uses the [HandlerFunctions attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-handlerfunctions-attribute) to call the **MessageHandler** method.

```AL
[Test]
[HandlerFunctions('MessageHandler')]
procedure ApproveRequestForPurchCreditMemo()
var
    PurchHeader: Record "Purchase Header";
begin
    ApproveRequestForPurchDocument(PurchHeader."Document Type"::"Credit Memo");
end;
```

## Related information

[Testing the application](devenv-testing-application)[AL methods](methods-auto/library)
---
layout: Conceptual
title: Create handler methods - Business Central | Microsoft Learn
canonicalUrl: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-creating-handler-methods
feedback_system: Standard
feedback_product_url: https://experience.dynamics.com/ideas/categories/?forum=e288ef32-82ed-e611-8101-5065f38b21f1&forumName=Dynamics%20365%20Business%20Central
ms.author: solsen
ms.reviewer: solsen
uhfHeaderId: MSDocsHeader-Dynamics365-BusinessCentral
search.app:
- businesscentral
- businesscentral-docs
search.audienceType: admin, developer
breadcrumb_path: /dynamics365/business-central/dev-itpro/breadcrumb/toc.json
ms.service: dynamics-365-business-central
recommendations: true
author: blrobl
description: Create test codeunits, test methods, and test pages to test your application. To automate tests, create special handler methods for UI interactions.
ms.date: 2025-01-08T00:00:00.0000000Z
ms.topic: how-to
locale: en-us
document_id: 941d8e77-be5a-ba5f-8e97-1099abfafbb8
document_version_independent_id: eab11fdf-d298-57e1-bd5c-802ea715d669
updated_at: 2025-05-07T13:00:00.0000000Z
original_content_git_url: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/live/dev-itpro/developer/devenv-creating-handler-methods.md
gitcommit: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/a55572d8fb9bed23263f20a06f4562a21591e6cc/dev-itpro/developer/devenv-creating-handler-methods.md
git_commit_id: a55572d8fb9bed23263f20a06f4562a21591e6cc
site_name: Docs
depot_name: NAV.dev-itpro
page_type: conceptual
toc_rel: toc.json
pdf_url_template: https://learn.microsoft.com/pdfstore/en-us/NAV.dev-itpro/{branchName}{pdfName}
feedback_help_link_type: ''
feedback_help_link_url: ''
word_count: 573
asset_id: developer/devenv-creating-handler-methods
moniker_range_name: 
monikers: []
item_type: Content
source_path: dev-itpro/developer/devenv-creating-handler-methods.md
cmProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/540ac133-a371-4dbb-8f94-28d6cc77a70b
spProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/60bfc045-f127-4841-9d00-ea35495a5800
platformId: f974cf32-48f4-0051-68cb-2f1950a66b88
---

# Create handler methods - Business Central | Microsoft Learn

You can create test codeunits, test methods, and test pages to test your application. We recommend that you create tests that can be automated. To create automated tests, you must write code to handle all UI interactions so that the tests don't require user interaction when they're running. To do this, you create special handler methods.

You can use the following handler methods:

| Method type | Purpose | Signature |
| --- | --- | --- |
| [MessageHandler](attributes/devenv-messagehandler-attribute) | Handles **Message** statements. | &lt;*Function name*&gt;(&lt;*Message*&gt;: Text[1024]) |
| [ConfirmHandler](attributes/devenv-confirmhandler-attribute) | Handles **Confirm** statements. | &lt;*Function name*&gt;(&lt;*Question*&gt;: Text[1024]; var &lt;*Reply*&gt;: Boolean) |
| [StrMenuHandler](attributes/devenv-strmenuhandler-attribute) | Handles **StrMenu** statements. | &lt;*Function name*&gt;(&lt;*Options*: Text[1024]; var &lt;*Choice*&gt;: Integer; &lt;Instruction&gt;: Text[1024]) |
| [PageHandler](attributes/devenv-pagehandler-attribute) | Handles specific pages that aren't run modally. | &lt;*Function name*&gt;(var &lt;Page&gt;: Page &lt;*page id*&gt;) &lt;*Function name*&gt;(var &lt;Page&gt;: TestPage &lt;*testpage id*&gt;) |
| [ModalPageHandler](attributes/devenv-modalpagehandler-attribute) | Handles specific pages that are run modally. | &lt;*Function name*&gt;(var &lt;Page&gt;: Page &lt;*page id*&gt;; var &lt;Response&gt;: Action) &lt;*Function name*&gt;(var &lt;Page&gt;: Page &lt;*testpage id*&gt;) |
| [ReportHandler](attributes/devenv-reporthandler-attribute) | Handles specific reports. If you create a **ReportHandler** method, then that method replaces all code for running the report, including the request page, and a **RequestPageHandler** isn't called. Only create a **RequestPageHandler** if you aren't using a ReportHandler. | &lt;*Function name*&gt;(var &lt;Report&gt;: Report &lt;*report id*&gt;) |
| [FilterPageHandler](attributes/devenv-filterpagehandler-attribute) | Handles a specific filter page. The FilterPageHandler tests the UI that is generated by a [FilterPageBuilder Data Type](methods-auto/filterpagebuilder/filterpagebuilder-data-type). | &lt;*Function name*&gt;(var &lt;Record1&gt;: RecordRef)[, var &lt;Record2&gt;: RecordRef] [, ...]): Boolean |
| [RequestPageHandler](attributes/devenv-requestpagehandler-attribute) | Handles the request page of a specific report. | &lt;*Function name*&gt;(var &lt;RequestPage&gt;: TestRequestPage) |
| [HyperlinkHandler](attributes/devenv-hyperlinkhandler-attribute) | Handles specific hyperlinks. | &lt;*Function name*&gt;(&lt;Hyperlink&gt;: Text[1024]) |
| [SendNotificationHandler](attributes/devenv-sendnotificationhandler-attribute) | Handles **Send** statements. | &lt;*Function name*&gt;(&lt;*TheNotification*&gt;: Notification): Boolean |
| [RecallNotificationHandler](attributes/devenv-recallnotificationhandler-attribute) | Handles **Recall** statements. | &lt;*Function name*&gt;(&lt;*TheNotification*&gt;: Notification): Boolean |
| [SessionSettingsHandler](attributes/devenv-sessionsettingshandler-attribute) | Handles **RequestSessionUpdate** statements. | &lt;*Function name*&gt;(var &lt;*SessionSettings*&gt;: SessionSettings): Boolean |

## How to create a handler method

To create a handler method, you set one of the handler attributes on a method. You must use the method signature specified for the handler attribute that you're using, as illustrated in this code example.

```AL
[MessageHandler]
procedure MessageHandler(Message: Text[1024])
begin
    Assert.IsTrue(StrPos(Message, MSG_HAS_BEEN_CREATED) > 0, Message);
end;
```

The parameters of the methods that are being handled are passed as parameters to the handler methods. For example, when **Message** is called in a test method, the parameter of the **Message** method is passed as the parameter of the **MessageHandler** method. For page and report handlers, the page, report, or request page is passed as the parameter of the **PageHandler**, **ModalPageHandler**, **ReportHandler**, or **RequestPageHandler**.

You can call handler methods from methods that have the [Test attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-test-attribute) and then specify the handler methods that it uses in the [HandlerFunctions attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-handlerfunctions-attribute). The code inside the test method should simulate that the UI was raised and some values entered or some actions were taken. You can specify more than one handler method by separating the handler method names with a comma.

Note

Every handler method that you enter in the [HandlerFunctions attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-handlerfunctions-attribute) of a test method must be called at least one time in the test method. If you run a test method that has a handler method listed that isn't called, then the test fails.

The following example shows a test method that uses the [HandlerFunctions attribute](/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-handlerfunctions-attribute) to call the **MessageHandler** method.

```AL
[Test]
[HandlerFunctions('MessageHandler')]
procedure ApproveRequestForPurchCreditMemo()
var
    PurchHeader: Record "Purchase Header";
begin
    ApproveRequestForPurchDocument(PurchHeader."Document Type"::"Credit Memo");
end;
```

## Related information

[Testing the application](devenv-testing-application)[AL methods](methods-auto/library)
---
layout: Conceptual
title: 'Application Testing Example: Testing Purchase Invoice Discounts - Business Central | Microsoft Learn'
canonicalUrl: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-test-application-example-purchase-invoice-discounts
feedback_system: Standard
feedback_product_url: https://experience.dynamics.com/ideas/categories/?forum=e288ef32-82ed-e611-8101-5065f38b21f1&forumName=Dynamics%20365%20Business%20Central
ms.author: solsen
ms.reviewer: solsen
uhfHeaderId: MSDocsHeader-Dynamics365-BusinessCentral
search.app:
- businesscentral
- businesscentral-docs
search.audienceType: admin, developer
breadcrumb_path: /dynamics365/business-central/dev-itpro/breadcrumb/toc.json
ms.service: dynamics-365-business-central
recommendations: true
author: blrobl
description: Example to demonstrate the application testing scenario.
ms.date: 2022-08-12T00:00:00.0000000Z
ms.topic: article
locale: en-us
document_id: 46e94f76-2e21-1b6e-3fb7-97ff2f992e7c
document_version_independent_id: 1165050e-a395-14be-3c43-2f613b738d16
updated_at: 2025-05-07T13:00:00.0000000Z
original_content_git_url: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/live/dev-itpro/developer/devenv-test-application-example-purchase-invoice-discounts.md
gitcommit: https://github.com/MicrosoftDocs/dynamics365smb-devitpro/blob/a55572d8fb9bed23263f20a06f4562a21591e6cc/dev-itpro/developer/devenv-test-application-example-purchase-invoice-discounts.md
git_commit_id: a55572d8fb9bed23263f20a06f4562a21591e6cc
site_name: Docs
depot_name: NAV.dev-itpro
page_type: conceptual
toc_rel: ../toc.json
pdf_url_template: https://learn.microsoft.com/pdfstore/en-us/NAV.dev-itpro/{branchName}{pdfName}
feedback_help_link_type: ''
feedback_help_link_url: ''
word_count: 873
asset_id: developer/devenv-test-application-example-purchase-invoice-discounts
moniker_range_name: 
monikers: []
item_type: Content
source_path: dev-itpro/developer/devenv-test-application-example-purchase-invoice-discounts.md
cmProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/0160afd6-d1cc-4233-b94c-d06c3230d644
spProducts:
- https://authoring-docs-microsoft.poolparty.biz/devrel/92494c58-7e81-4229-ae85-bb895913ffe3
platformId: 68cf9b16-4742-1c8b-4318-26c2534819e4
---

# Application Testing Example: Testing Purchase Invoice Discounts - Business Central | Microsoft Learn

Before you release a customized Dynamics 365 Business Central application to a production environment, you must test the application. This walkthrough demonstrates how to use the test codeunits and test libraries to test an application.

## About this example

You have modified codeunit 70, Purch-Calc.Discount, which is a codeunit in the CRONUS International Ltd. database. You want to test the functionality of the customized codeunit before you offer the customized application for sale. You create a new test codeunit with new test methods to test the Purch-Calc.Discount codeunit. During development, You use the application test libraries to help write a test with fewer lines of code.

## Prerequisites

To complete this example, you will need:

- Dynamics 365 Business Central with a developer license.
- The CRONUS International Ltd. demo data company.
- To import the Test Toolkit.

## Task 1: Create the test codeunit and method

1. Create a new codeunit and specifies that it is a test codeunit.
2. Define the scenario that you want to verify, and add a test method to test the Purch-Calc.Discount functionality.

    Tip

    By default, methods in test codeunits are test methods unless you specify otherwise.

### Guidelines

- In this example, the name of the test method consists of the tested functionality, Purchase Invoice Discount Calculation, and relevant parameters that affect the test result. We recommend that you follow this naming pattern for your test methods also. In our example, the following parameters are introduced:
- `PInv` for the document that is tested, purchase invoices. You can apply the same test to purchase orders or purchase credit memos. Also, we recommend that you have mirrored sets of tests for the sales area.
- `Above`. It is a good practice to have tests for positive and negative scenarios. In this test, Isaac wants to check that discount come into effect when the document amount is above a minimum amount. But the amount in the document can be also less than or equal to the minimum amount.
- Isaac first defines the test scenario [SCENARIO], then details it with the GIVEN-THEN-WHEN notation. Finally, Isaac adds the AL code.The code in this test method prepares the test data by setting a random discount percent, a minimum amount, and a document amount. Then, it creates a purchase document with a line and runs the Purch-Calc.Discount codeunit, which contains the code that is being tested. Finally, it verifies the results of running the Purch-Calc.Discount codeunit and raises an error if the results are not as expected.
- You can create additional test methods in this test codeunit to test other aspects of vendor discounts. These test methods should include negative tests, which validate that the code being tested works as intended under failing conditions.

## Task 2: Create a helper method

Tne next task is to create a helper method that generates data for the test. The helper method can be reused if you decide to extend test coverage.

### Guidelines

- The code in the helper method prepares data for the test by creating a new vendor, setting up the invoice discount, and creating a purchase document with an item. Because this helper method is not specific to the test itself, you can reuse it for similar tests. For example, you can call it with other parameters and create a purchase credit memo, or set up 0% discount, or create a document where the total amount is less than the minimum amount that is specified in **Vendor Invoice Disc.** table.

Note

This test code does not guarantee that the state of the database after you run the test is the same as the state of the database before you run the test.

## Code

```AL
codeunit 50111 "ERM Vendor Discount"
{
    // Specifies the codeunit to be a test codeunit
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    // Makes the method a test method
    [Test]

    // Adds the test logic to the test method
    procedure PurchInvDiscCalculationPInvAbove()

    var
        PurchLine: Record "Purchase Line";
        MinAmount: Decimal;
        DocAmount: Decimal;
        DiscountPct: Decimal;
        PurchCalcDisc: Codeunit "Purch.-Calc.Discount";

    begin
        // [SCENARIO] "Inv. Discount Amount" should be calculated on Purchase Invoice (in LCY), where Invoice amount is
        // above the minimal amount required for invoice discount calculation.
        // [GIVEN] Vendor with invoice discount percentage "D" for minimal amount "A" in LCY
        // [GIVEN] Create purchase invoice with one line and amount >"A"
        DiscountPct := RandomNumberGenerator.RandDec(100, 5);
        MinAmount := RandomNumberGenerator.RandDec(1000, 2);
        DocAmount := MinAmount + RandomNumberGenerator.RandDec(100, 2);
        CreatePurchDocument(PurchLine, PurchLine."Document Type"::Invoice, DocAmount, MinAmount, DiscountPct);
        // [WHEN] Calculate invoice discount for purchase document (line)
        PurchCalcDisc.RUN(PurchLine);
        // [THEN] "Inv. Discount Amount" = Amount "A" * discount "D" / 100
        PurchLine.Find;
        Assert.AreEqual(Round(PurchLine."Line Amount" * DiscountPct / 100), PurchLine."Inv. Discount Amount", PurchInvDiscErr);
    end;

    // Creates the test helper method
    local procedure CreatePurchDocument(var PurchLine: Record "Purchase Line"; DocumentType: Option; DocAmount: Decimal; MinAmount: Decimal; DiscountPct: Decimal)

    var
        VendorInvoiceDisc: Record "Vendor Invoice Disc.";
        PurchaseHeader: Record "Purchase Header";
        VendorNo: Code[30];

    begin
        // Create vendor
        VendorNo := LibraryPurchase.CreateVendorNo;
        // Create vendor invoice discount
        VendorInvoiceDisc.Init;
        VendorInvoiceDisc.Code := VendorNo;
        VendorInvoiceDisc.Validate("Currency Code", '');
        VendorInvoiceDisc.Validate("Minimum Amount", MinAmount);
        VendorInvoiceDisc.Validate("Discount %", DiscountPct);
        VendorInvoiceDisc.Insert(TRUE);
        // Create purchase line
        LibraryPurchase.CreatePurchaseDocumentWithItem(PurchaseHeader, Purchline, DocumentType, VendorNo, '', 1, '', 0D);
        PurchLine.Validate("Direct Unit Cost", DocAmount);
        PurchLine.Modify(TRUE);
    end;

    var
        RandomNumberGenerator: Codeunit "Library - Random";
        LibraryPurchase: Codeunit "Library - Purchase";
        Assert: Codeunit Assert;
        myInt: Integer;
        PurchInvDiscErr: Label 'The Purchase Invoice Discount Amount was not calculated correctly.';

}
```

## Related information

[Testing the Application](devenv-testing-application)
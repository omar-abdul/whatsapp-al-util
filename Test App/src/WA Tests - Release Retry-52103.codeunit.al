namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52103 "WA Tests - Release Retry"
{
    Subtype = Test;


    [Test]
    procedure ReleaseClaimToPendingRetriesWhenWithinLimit()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize(3);
        CreateProcessingQueueEntry(Queue, 0);

        Assert.IsTrue(
          QueueState.ReleaseClaimToPending(Queue."Entry No.", 'temporary error', 15000),
          'Expected release to pending to succeed within retry limit.');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected status Pending.');
        Assert.AreEqual(1, Queue."Retry Count", 'Expected Retry Count to increment.');
        Assert.AreNotEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be set for retry.');
    end;

    [Test]
    procedure ReleaseClaimToPendingFailsWhenRetryLimitExceeded()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize(0);
        CreateProcessingQueueEntry(Queue, 0);

        Assert.IsFalse(
          QueueState.ReleaseClaimToPending(Queue."Entry No.", 'fatal error', 10000),
          'Expected release to return false when retry limit is exceeded.');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Failed, Queue."Message Status", 'Expected status Failed when retries are exhausted.');
        Assert.AreEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be cleared on terminal failure.');
    end;

    [Test]
    procedure ReleaseClaimToPendingReturnsFalseWhenEntryNotProcessing()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize(3);
        CreatePendingQueueEntry(Queue);

        Assert.IsFalse(QueueState.ReleaseClaimToPending(Queue."Entry No.", 'error', 10000), 'Expected false when entry is not in Processing status.');
    end;

    local procedure Initialize(RetryAttempts: Integer)
    var
        Queue: Record "WhatsApp Message Queue";
        Setup: Record "WhatsApp Setup";
    begin
        Queue.DeleteAll();
        Setup.DeleteAll();
        Setup.Init();
        Setup.Insert(true);
        Setup.Validate("Retry Attempts", RetryAttempts);
        Setup.Modify(true);
    end;

    local procedure CreateProcessingQueueEntry(var Queue: Record "WhatsApp Message Queue"; RetryCount: Integer)
    var
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Recipient Phone Number" := '971500222222';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"body":"x"}');
        Queue."Date Created" := Today();
        Queue."Message Status" := Queue."Message Status"::Processing;
        Queue."Retry Count" := RetryCount;
        Queue."Processing Worker Id" := 'Worker-A';
        Queue."Processing Started At" := CurrentDateTime();
        Queue.Insert(true);
    end;

    local procedure CreatePendingQueueEntry(var Queue: Record "WhatsApp Message Queue")
    var
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Recipient Phone Number" := '971500333333';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"body":"x"}');
        Queue."Date Created" := Today();
        Queue."Message Status" := Queue."Message Status"::Pending;
        Queue.Insert(true);
    end;
}

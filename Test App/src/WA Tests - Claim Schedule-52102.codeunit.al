namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;



codeunit 52102 "WA Tests - Claim Schedule"
{
    Subtype = Test;


    [Test]
    procedure TryClaimForSendClaimsEligiblePendingEntry()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Pending, 0DT);


        Assert.IsTrue(QueueState.TryClaimForSend(Queue."Entry No.", 'Worker-A'), 'Expected claim to succeed for pending entry.');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Processing, Queue."Message Status", 'Expected entry to be Processing after claim.');
        Assert.AreEqual(1, Queue."Attempt Count", 'Expected Attempt Count to be incremented.');
        Assert.AreEqual('Worker-A', Queue."Processing Worker Id", 'Expected worker id to be set by claim.');
    end;

    [Test]
    procedure TryClaimForSendFailsForFutureNextAttempt()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Pending, CurrentDateTime() + 60000);

        Assert.IsFalse(QueueState.TryClaimForSend(Queue."Entry No.", 'Worker-A'), 'Claim must fail when Next Attempt At is in the future.');
    end;

    [Test]
    procedure TryScheduleTaskForQueueSetsScheduledFields()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Pending, 0DT);

        Assert.IsTrue(QueueState.TryScheduleTaskForQueue(Queue."Entry No.", 10000, 'UnitTest'), 'Expected scheduling to succeed for pending entry.');

        Queue.Get(Queue."Entry No.");
        Assert.AreNotEqual(0DT, Queue."Scheduled At", 'Expected Scheduled At to be set.');
        Assert.AreEqual(Queue."Scheduled At", Queue."Next Attempt At", 'Expected Next Attempt At to align with Scheduled At.');
        Assert.AreEqual('UnitTest', Queue."Scheduled By", 'Expected Scheduled By to be persisted.');
    end;

    [Test]
    procedure TryScheduleTaskForQueueFailsWhenAlreadyScheduledInFuture()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Pending, 0DT);
        Queue."Scheduled At" := CurrentDateTime() + 120000;
        Queue.Modify(true);

        Assert.IsFalse(QueueState.TryScheduleTaskForQueue(Queue."Entry No.", 5000, 'UnitTest'), 'Expected second scheduling attempt to be rejected.');
    end;

    [Test]
    procedure GetRetryDelayMsDefaultsToThirtySecondsForMissingEntry()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        DelayMs: Integer;
    begin
        Initialize();

        DelayMs := QueueState.GetRetryDelayMs(999999);
        Assert.AreEqual(30000, DelayMs, 'Expected missing entry fallback delay to be 30000 ms.');
    end;

    local procedure Initialize()
    var
        Queue: Record "WhatsApp Message Queue";
    begin
        Queue.DeleteAll();
    end;

    local procedure CreateQueueEntry(var Queue: Record "WhatsApp Message Queue"; Status: Enum "Message Status Type"; NextAttemptAt: DateTime)
    var
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Recipient Phone Number" := '971500111111';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"body":"x"}');
        Queue."Date Created" := Today();
        Queue."Message Status" := Status;
        Queue."Next Attempt At" := NextAttemptAt;
        Queue.Insert(true);
    end;
}

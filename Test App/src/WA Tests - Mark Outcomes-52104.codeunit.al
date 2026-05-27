namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52104 "WA Tests - Mark Outcomes"
{
    Subtype = Test;


    [Test]
    procedure MarkSendSuccessAcceptedSetsSentAndStoresId()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateProcessingQueueEntry(Queue);

        QueueState.MarkSendSuccess(Queue."Entry No.", 'accepted', 'wamid.100');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Sent, Queue."Message Status", 'Expected Sent for accepted status.');
        Assert.AreEqual('wamid.100', Queue."WhatsApp Message ID", 'Expected WhatsApp message id to be stored.');
        Assert.AreEqual('', Queue."Processing Worker Id", 'Expected processing worker to be cleared on success.');
    end;

    [Test]
    procedure MarkSendSuccessHeldForQualitySetsOnHold()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateProcessingQueueEntry(Queue);

        QueueState.MarkSendSuccess(Queue."Entry No.", 'held_for_quality_assessment', 'wamid.101');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::"On Hold", Queue."Message Status", 'Expected On Hold for held_for_quality_assessment status.');
    end;

    [Test]
    procedure MarkSendSuccessUnknownStatusFallsBackToFailed()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateProcessingQueueEntry(Queue);

        QueueState.MarkSendSuccess(Queue."Entry No.", 'delivered', 'wamid.102');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Failed, Queue."Message Status", 'Expected unknown status text to map to Failed.');
    end;

    [Test]
    procedure MarkSendFailureSetsFailedAndErrorMessage()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();
        CreateProcessingQueueEntry(Queue);

        QueueState.MarkSendFailure(Queue."Entry No.", 'Service unavailable');

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Failed, Queue."Message Status", 'Expected status Failed.');
        Assert.AreNotEqual('', Queue."Error Message", 'Expected Error Message to be stored.');
        Assert.AreNotEqual(0DT, Queue."Last Error At", 'Expected Last Error At to be stamped.');
    end;

    local procedure Initialize()
    var
        Queue: Record "WhatsApp Message Queue";
    begin
        Queue.DeleteAll();
    end;

    local procedure CreateProcessingQueueEntry(var Queue: Record "WhatsApp Message Queue")
    var
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Recipient Phone Number" := '971500444444';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"body":"x"}');
        Queue."Date Created" := Today();
        Queue."Message Status" := Queue."Message Status"::Processing;
        Queue."Processing Worker Id" := 'Worker-A';
        Queue."Processing Started At" := CurrentDateTime();
        Queue.Insert(true);
    end;
}

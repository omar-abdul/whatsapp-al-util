namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52106 "WA Tests - Reset Retry"
{
    Subtype = Test;


    [Test]
    procedure ResetMessageForRetryResetsFailedMessage()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Failed);
        Queue."Retry Count" := 2;
        Queue."Error Message" := 'x';
        Queue."Last Error At" := CurrentDateTime();
        Queue.Modify(true);

        WhatsappMgmt.ResetMessageForRetry(Queue);

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected message to reset to Pending.');
        Assert.AreEqual(0, Queue."Retry Count", 'Expected Retry Count to reset.');
        Assert.AreEqual('', Queue."Error Message", 'Expected Error Message to be cleared.');
        Assert.AreNotEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be set.');
    end;

    [Test]
    procedure ResetMessageForRetryResetsOnHoldMessage()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::"On Hold");

        WhatsappMgmt.ResetMessageForRetry(Queue);

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected On Hold message to be reset to Pending.');
    end;

    [Test]
    procedure ResetMessageForRetryErrorsForProcessingMessage()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Processing);
        Queue."Processing Worker Id" := 'Worker-A';
        Queue.Modify(true);

        asserterror WhatsappMgmt.ResetMessageForRetry(Queue);
        Assert.AreNotEqual('', GetLastErrorText(), 'Expected error text for Processing status.');
    end;

    [Test]
    procedure ResetMessageForRetryErrorsForPendingMessage()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();
        CreateQueueEntry(Queue, Queue."Message Status"::Pending);

        asserterror WhatsappMgmt.ResetMessageForRetry(Queue);
        Assert.AreNotEqual('', GetLastErrorText(), 'Expected error text for Pending status.');
    end;

    [Test]
    procedure ResetMessageForRetryErrorsForMissingEntry()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();
        Queue.Init();
        Queue."Entry No." := 999999;

        asserterror WhatsappMgmt.ResetMessageForRetry(Queue);
        Assert.AreNotEqual('', GetLastErrorText(), 'Expected error text for missing entry.');
    end;

    local procedure Initialize()
    var
        Queue: Record "Whatsapp Message Queue";
    begin
        Queue.DeleteAll();
    end;

    local procedure CreateQueueEntry(var Queue: Record "Whatsapp Message Queue"; Status: Enum "Message Status Type")
    var
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Reciepient Phone Number" := '971500777777';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"body":"x"}');
        Queue."Date Created" := Today();
        Queue."Message Status" := Status;
        Queue.Insert(true);
    end;
}

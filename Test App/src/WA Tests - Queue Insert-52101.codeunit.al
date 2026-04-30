namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52101 "WA Tests - Queue Insert"
{
    Subtype = Test;


    [Test]
    procedure InsertMessageQueueCreatesPendingEntryWithBlob()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();

        Assert.IsTrue(
          WhatsappMgmt.InsertMessageQueue('971500000001', 'welcome_template', 'en', '{"name":"John"}', 'REF-1', 'Customer', 18),
          'InsertMessageQueue returned false.');

        Queue.FindLast();
        Assert.AreNotEqual(0, Queue."Entry No.", 'Expected a non-zero Entry No.');
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected Message Status to be Pending.');
        Assert.AreNotEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be initialized.');

        Assert.IsTrue(
          WhatsappMgmt.TryGetComponentsText(Queue."Entry No.", ComponentsText, ErrorText),
          StrSubstNo('Expected blob components to be readable. Error: %1', ErrorText));

        Assert.AreEqual('{"name":"John"}', ComponentsText, StrSubstNo('Unexpected components text: %1', ComponentsText));
    end;

    [Test]
    procedure InsertMessageQueueWithMediaFalseUsesPendingAndImmediateAttempt()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();

        Assert.IsTrue(
          WhatsappMgmt.InsertMessageQueue('971500000002', 'invoice_template', 'en', '{"invoice":"1001"}', 'REF-2', 'Sales Invoice', 112, false, Queue.RecordId),
          'InsertMessageQueue overload returned false.');

        Queue.FindLast();
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected status Pending when WithMedia is false.');
        Assert.AreNotEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be initialized when WithMedia is false.');
    end;

    [Test]
    procedure TryGetComponentsTextFailsForMissingQueueEntry()
    var
        Assert: Codeunit "Assert";
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();

        Assert.IsFalse(WhatsappMgmt.TryGetComponentsText(999999, ComponentsText, ErrorText), 'TryGetComponentsText should fail for missing queue entry.');
        Assert.AreNotEqual('', ErrorText, 'Expected an error message for missing queue entry.');
    end;

    local procedure Initialize()
    var
        Queue: Record "Whatsapp Message Queue";
    begin
        Queue.DeleteAll();
    end;
}

namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52101 "WA Tests - Queue Insert"
{
    Subtype = Test;


    [Test]
    procedure QueueTemplateMessageCreatesPendingEntryWithBlob()
    var
        Assert: Codeunit "Assert";
        WhatsAppMgmt: Codeunit "WhatsApp Mgmt";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();

        Assert.IsTrue(
          WhatsAppMgmt.QueueTemplateMessage('971500000001', 'welcome_template', 'en', '{"name":"John"}', 'REF-1', 'Customer', 18),
          'QueueTemplateMessage returned false.');

        Queue.FindLast();
        Assert.AreNotEqual(0, Queue."Entry No.", 'Expected a non-zero Entry No.');
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected Message Status to be Pending.');
        Assert.AreNotEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be initialized.');

        Assert.IsTrue(
          QueueState.TryGetComponentsText(Queue."Entry No.", ComponentsText, ErrorText),
          StrSubstNo('Expected blob components to be readable. Error: %1', ErrorText));

        Assert.AreEqual('{"name":"John"}', ComponentsText, StrSubstNo('Unexpected components text: %1', ComponentsText));
    end;

    [Test]
    procedure QueueTemplateMessageWithMediaFalseUsesPendingAndImmediateAttempt()
    var
        Assert: Codeunit "Assert";
        WhatsAppMgmt: Codeunit "WhatsApp Mgmt";
        Queue: Record "WhatsApp Message Queue";
    begin
        Initialize();

        Assert.IsTrue(
          WhatsAppMgmt.QueueTemplateMessage('971500000002', 'invoice_template', 'en', '{"invoice":"1001"}', 'REF-2', 'Sales Invoice', 112, false, Queue.RecordId),
          'QueueTemplateMessage overload returned false.');

        Queue.FindLast();
        Assert.AreEqual(Queue."Message Status"::Pending, Queue."Message Status", 'Expected status Pending when WithMedia is false.');
        Assert.AreNotEqual(0DT, Queue."Next Attempt At", 'Expected Next Attempt At to be initialized when WithMedia is false.');
    end;

    [Test]
    procedure TryGetComponentsTextFailsForMissingQueueEntry()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();

        Assert.IsFalse(QueueState.TryGetComponentsText(999999, ComponentsText, ErrorText), 'TryGetComponentsText should fail for missing queue entry.');
        Assert.AreNotEqual('', ErrorText, 'Expected an error message for missing queue entry.');
    end;

    local procedure Initialize()
    var
        Queue: Record "WhatsApp Message Queue";
    begin
        Queue.DeleteAll();
    end;
}

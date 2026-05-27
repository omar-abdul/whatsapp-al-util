namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52105 "WA Tests - Components"
{
    Subtype = Test;


    [Test]
    procedure TryGetComponentsTextReturnsConcatenatedMultiLinePayload()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();
        CreateQueueEntryWithComponents(Queue, '{"a":1}');

        Assert.IsTrue(QueueState.TryGetComponentsText(Queue."Entry No.", ComponentsText, ErrorText), 'Expected components to be readable.');
        Assert.AreEqual('{"a":1}', ComponentsText, 'Unexpected components payload after read.');
    end;

    [Test]
    procedure TryGetComponentsTextFailsWhenBlobHasNoValue()
    var
        Assert: Codeunit "Assert";
        QueueState: Codeunit "WA Queue State Mgt";
        Queue: Record "WhatsApp Message Queue";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();
        CreateQueueEntryWithoutComponents(Queue);

        Assert.IsFalse(QueueState.TryGetComponentsText(Queue."Entry No.", ComponentsText, ErrorText), 'Expected failure when blob has no value.');
        Assert.AreNotEqual('', ErrorText, 'Expected error text for empty blob.');
    end;

    local procedure Initialize()
    var
        Queue: Record "WhatsApp Message Queue";
    begin
        Queue.DeleteAll();
    end;

    local procedure CreateQueueEntryWithComponents(var Queue: Record "WhatsApp Message Queue"; Payload: Text)
    var
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Recipient Phone Number" := '971500555555';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Payload);
        Queue."Date Created" := Today();
        Queue."Message Status" := Queue."Message Status"::Pending;
        Queue.Insert(true);
    end;

    local procedure CreateQueueEntryWithoutComponents(var Queue: Record "WhatsApp Message Queue")
    begin
        Queue.Init();
        Queue."Recipient Phone Number" := '971500666666';
        Queue."Template Name" := 'template';
        Queue."Language Code" := 'en';
        Queue."Date Created" := Today();
        Queue."Message Status" := Queue."Message Status"::Pending;
        Queue.Insert(true);
    end;
}

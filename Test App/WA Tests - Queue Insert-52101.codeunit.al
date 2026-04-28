namespace DefaultPublisher.TestApp;

codeunit 52101 "WA Tests - Queue Insert"
{
    Subtype = Test;
    TestIsolation = Function;

    [Test]
    procedure InsertMessageQueueCreatesPendingEntryWithBlob()
    var
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();

        if not WhatsappMgmt.InsertMessageQueue('971500000001', 'welcome_template', 'en', '{"name":"John"}', 'REF-1', 'Customer', 18) then
            Error('InsertMessageQueue returned false.');

        Queue.FindLast();
        if Queue."Entry No." = 0 then
            Error('Expected a non-zero Entry No.');
        if Queue."Message Status" <> Queue."Message Status"::Pending then
            Error('Expected Message Status to be Pending.');
        if Queue."Next Attempt At" = 0DT then
            Error('Expected Next Attempt At to be initialized.');

        if not WhatsappMgmt.TryGetComponentsText(Queue."Entry No.", ComponentsText, ErrorText) then
            Error('Expected blob components to be readable. Error: %1', ErrorText);

        if ComponentsText <> '{"name":"John"}' then
            Error('Unexpected components text: %1', ComponentsText);
    end;

    [Test]
    procedure InsertMessageQueueWithMediaFalseUsesPendingAndImmediateAttempt()
    var
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
    begin
        Initialize();

        if not WhatsappMgmt.InsertMessageQueue('971500000002', 'invoice_template', 'en', '{"invoice":"1001"}', 'REF-2', 'Sales Invoice', 112, false, Queue.RecordId) then
            Error('InsertMessageQueue overload returned false.');

        Queue.FindLast();
        if Queue."Message Status" <> Queue."Message Status"::Pending then
            Error('Expected status Pending when WithMedia is false.');
        if Queue."Next Attempt At" = 0DT then
            Error('Expected Next Attempt At to be initialized when WithMedia is false.');
    end;

    [Test]
    procedure TryGetComponentsTextFailsForMissingQueueEntry()
    var
        WhatsappMgmt: Codeunit "Whatsapp Mgmt";
        ComponentsText: Text;
        ErrorText: Text;
    begin
        Initialize();

        if WhatsappMgmt.TryGetComponentsText(999999, ComponentsText, ErrorText) then
            Error('TryGetComponentsText should fail for missing queue entry.');

        if ErrorText = '' then
            Error('Expected an error message for missing queue entry.');
    end;

    local procedure Initialize()
    var
        Queue: Record "Whatsapp Message Queue";
    begin
        Queue.DeleteAll();
    end;
}

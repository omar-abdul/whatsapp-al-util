namespace SarinAnalytics;

codeunit 51112 "WA Queue Processor"
{
    internal procedure ProcessQueueEntry(EntryNo: Integer; WorkerId: Text[100]; RetrySource: Text[50]): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        WhatsAppSetup: Record "WhatsApp Setup";
        WhatsAppMgmt: Codeunit "WhatsApp Mgmt";
        QueueState: Codeunit "WA Queue State Mgt";
        ComponentsText: Text;
        ErrorText: Text;
        StatusText: Text;
        WhatsAppMessageId: Text;
        RetryDelayMs: Integer;
        ShouldRetry: Boolean;
    begin
        if EntryNo = 0 then
            exit(false);

        WhatsAppSetup.Get();
        if not QueueState.TryClaimForSend(EntryNo, WorkerId) then
            exit(false);

        RetryDelayMs := QueueState.GetRetryDelayMs(EntryNo);
        if not QueueState.TryGetComponentsText(EntryNo, ComponentsText, ErrorText) then begin
            ShouldRetry := QueueState.ReleaseClaimToPending(EntryNo, ErrorText, RetryDelayMs);
            ScheduleRetryIfNeeded(EntryNo, ShouldRetry, RetryDelayMs, RetrySource + '-Components');
            exit(false);
        end;

        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if WhatsAppMgmt.SafeSendTemplateMessageIndividual(MessageQueue."Recipient Phone Number", MessageQueue."Template Name", MessageQueue."Language Code", ComponentsText, StatusText, WhatsAppMessageId) then begin
            QueueState.MarkSendSuccess(EntryNo, StatusText, WhatsAppMessageId);
            exit(true);
        end;

        ShouldRetry := QueueState.ReleaseClaimToPending(EntryNo, StatusText, RetryDelayMs);
        ScheduleRetryIfNeeded(EntryNo, ShouldRetry, RetryDelayMs, RetrySource + '-Retry');
        exit(false);
    end;

    local procedure ScheduleRetryIfNeeded(EntryNo: Integer; ShouldRetry: Boolean; RetryDelayMs: Integer; ScheduledBy: Text[50])
    var
        MessageQueue: Record "WhatsApp Message Queue";
        WhatsAppSetup: Record "WhatsApp Setup";
        Dispatcher: Codeunit "WA Dispatcher";
    begin
        if not ShouldRetry then
            exit;

        if not WhatsAppSetup.Get() then
            exit;

        if WhatsAppSetup."Dispatch Method" <> WhatsAppSetup."Dispatch Method"::"Task Scheduler" then
            exit;

        if MessageQueue.Get(EntryNo) then
            Dispatcher.ScheduleTask(MessageQueue, RetryDelayMs, ScheduledBy);
    end;
}

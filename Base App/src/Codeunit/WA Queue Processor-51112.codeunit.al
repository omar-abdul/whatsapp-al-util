namespace SarinAnalytics;

codeunit 51112 "WA Queue Processor"
{
    internal procedure ProcessQueueEntry(EntryNo: Integer; WorkerId: Text[100]; RetrySource: Text[50]): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        WhatsAppMgmt: Codeunit "WhatsApp Mgmt";
        QueueState: Codeunit "WA Queue State Mgt";
        ComponentsText: Text;
        ErrorText: Text;
        StatusText: Text;
        WhatsAppMessageId: Text;
        RetryDelayMs: Integer;
        ShouldRetry: Boolean;
        ApiError: Codeunit "WA Api Error";
        Logger: Codeunit Logger;
    begin
        if EntryNo = 0 then
            exit(false);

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

        if WhatsAppMgmt.SendTemplateMessageIndividual(MessageQueue."Recipient Phone Number", MessageQueue."Template Name", MessageQueue."Language Code", ComponentsText, StatusText, WhatsAppMessageId) then begin
            QueueState.MarkSendSuccess(EntryNo, StatusText, WhatsAppMessageId);
            exit(true);
        end;

        Logger.LogWithContext(
            'WhatsApp send failed: ' + StatusText,
            'Error',
            'WA Queue Processor.ProcessQueueEntry',
            EntryNo,
            0,
            MessageQueue."Reference No.");

        if ApiError.IsNonRetryableFailure(StatusText) then begin
            QueueState.MarkSendFailure(EntryNo, StatusText);
            exit(false);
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

        if not WhatsAppSetup.GetDefault(WhatsAppSetup) then
            exit;

        if WhatsAppSetup."Dispatch Method" <> WhatsAppSetup."Dispatch Method"::"Task Scheduler" then
            exit;

        if MessageQueue.Get(EntryNo) then
            Dispatcher.ScheduleTask(MessageQueue, RetryDelayMs, ScheduledBy);
    end;
}

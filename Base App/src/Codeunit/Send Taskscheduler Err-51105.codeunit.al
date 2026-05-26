namespace SarinAnalytics;

codeunit 51105 "Send Taskscheduler Err"
{
    TableNo = "WhatsApp Message Queue";
    trigger onRun()
    begin
        HandleFailure(Rec);
    end;

    local procedure HandleFailure(var MessageQueue: Record "WhatsApp Message Queue")
    var
        QueueState: Codeunit "WA Queue State Mgt";
        RetryDelayMs: Integer;
    begin
        if MessageQueue."Entry No." = 0 then
            exit;

        RetryDelayMs := QueueState.GetRetryDelayMs(MessageQueue."Entry No.");
        QueueState.HandleUnhandledTaskSchedulerSendFailure(MessageQueue."Entry No.", GetLastErrorText(), RetryDelayMs, 'TaskScheduler-Err');
    end;
}
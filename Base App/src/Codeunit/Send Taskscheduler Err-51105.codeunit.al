namespace SarinAnalytics;

codeunit 51105 "Send Taskscheduler Err"
{
    TableNo = "Whatsapp Message Queue";
    trigger onRun()
    begin
        HandleFailure(Rec);
    end;

    local procedure HandleFailure(var MessageQueue: Record "Whatsapp Message Queue")
    var
        WAMgmt: Codeunit "Whatsapp Mgmt";
        RetryDelayMs: Integer;
    begin
        if MessageQueue."Entry No." = 0 then
            exit;

        RetryDelayMs := WAMgmt.GetRetryDelayMs(MessageQueue."Entry No.");
        WAMgmt.HandleUnhandledTaskSchedulerSendFailure(MessageQueue."Entry No.", GetLastErrorText(), RetryDelayMs, 'TaskScheduler-Err');
    end;
}
namespace SarinAnalytics;

codeunit 51104 "Send Taskscheduler"
{
    TableNo = "Whatsapp Message Queue";
    trigger OnRun()
    begin
        SendMessage(Rec);
    end;

    procedure SendMessage(var WAMsg: Record "Whatsapp Message Queue")
    var
        WAsetup: Record "Whatsapp Setup";
        WAmgmt: Codeunit "Whatsapp Mgmt";
        Dispatcher: Codeunit "WA Dispatcher";
        CmpText: Text;
        ErrorText: Text;
        StatusTxt: Text;
        WAId: Text;
        WorkerId: Text[100];
        ShouldRetry: Boolean;
        RetryDelayMs: Integer;
    begin
        if WAmsg."Entry No." = 0 then
            exit;

        WAsetup.Get();
        WorkerId := 'TaskScheduler-Send';
        if not WAmgmt.TryClaimForSend(WAmsg."Entry No.", WorkerId) then
            exit;
        RetryDelayMs := WAmgmt.GetRetryDelayMs(WAmsg."Entry No.");

        if not WAmgmt.TryGetComponentsText(WAmsg."Entry No.", CmpText, ErrorText) then begin
            ShouldRetry := WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", ErrorText, RetryDelayMs);
            if ShouldRetry and (WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Task Scheduler") then
                Dispatcher.ScheduleTask(WAmsg, RetryDelayMs, 'TaskScheduler-Components');
            exit;
        end;

        if WAmgmt.SafeSendMessageTypeIndividual(WAmsg."Reciepient Phone Number", WAmsg."Template Name", WAmsg."Language Code", CmpText, StatusTxt, WAId) then begin
            WAmgmt.MarkSendSuccess(WAmsg."Entry No.", StatusTxt, WAId);
        end else begin
            ShouldRetry := WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", StatusTxt, RetryDelayMs);
            if ShouldRetry and (WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Task Scheduler") then
                Dispatcher.ScheduleTask(WAmsg, RetryDelayMs, 'TaskScheduler-Retry');
        end;
    end;
}
namespace SarinAnalytics;

using System.Threading;


codeunit 51101 "WA Dispatcher"
{
    TableNo = "Job Queue Entry";
    procedure ProcessMsgQueue()
    var
        WAmsg: Record "Whatsapp Message Queue";
        RecordsProcessed: Integer;
        WAsetup: Record "Whatsapp Setup";
        WAmgmt: Codeunit "Whatsapp Mgmt";
        CmpText: Text;
        ErrorText: Text;
        StatusTxt: Text;
        WAId: Text;
        WorkerId: Text[100];
        ShouldRetry: Boolean;
        RetryDelayMs: Integer;

    begin
        RecordsProcessed := 0;
        WorkerId := 'Dispatcher-JobQueue';
        WAsetup.Get();

        WAmsg.SetFilter("Message Status", '%1', WAmsg."Message Status"::Pending);
        WAmsg.SetFilter("Retry Count", '<=%1', WAsetup."Retry Attempts");
        WAmsg.SetFilter("Next Attempt At", '..%1|%2', CurrentDateTime(), 0DT);
        if WAmsg.FindSet() then begin
            repeat
                if WAmgmt.TryClaimForSend(WAmsg."Entry No.", WorkerId) then begin
                    RetryDelayMs := WAmgmt.GetRetryDelayMs(WAmsg."Entry No.");
                    if not WAmgmt.TryGetComponentsText(WAmsg."Entry No.", CmpText, ErrorText) then begin
                        ShouldRetry := WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", ErrorText, RetryDelayMs);
                        if ShouldRetry and (WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Task Scheduler") then
                            ScheduleTask(WAmsg, RetryDelayMs, 'Dispatcher-MissingComponents');
                    end else begin
                        if WAmgmt.SafeSendMessageTypeIndividual(WAmsg."Reciepient Phone Number", WAmsg."Template Name", WAmsg."Language Code", CmpText, StatusTxt, WAId) then begin
                            WAmgmt.MarkSendSuccess(WAmsg."Entry No.", StatusTxt, WAId);
                            RecordsProcessed += 1;
                        end else begin
                            ShouldRetry := WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", StatusTxt, RetryDelayMs);
                            if ShouldRetry and (WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Task Scheduler") then
                                ScheduleTask(WAmsg, RetryDelayMs, 'Dispatcher-Retry');
                        end;
                    end;
                end;

                if RecordsProcessed >= 100 then
                    exit;

            until WAmsg.Next() = 0;
        end;
    end;



    internal procedure ScheduleTask(var WAmsg: Record "Whatsapp Message Queue"; Delayms: Integer; ScheduledBy: Text[50]): Boolean
    var
        NotBefore: DateTime;
        WAmgmt: Codeunit "Whatsapp Mgmt";

    begin
        if not WAmgmt.TryScheduleTaskForQueue(WAmsg."Entry No.", DelayMs, ScheduledBy) then
            exit(false);
        NotBefore := CurrentDateTime() + DelayMs;
        TaskScheduler.CreateTask(Codeunit::"Send Taskscheduler", Codeunit::"Send Taskscheduler Err", true, CompanyName, NotBefore, Wamsg.RecordId);
        exit(true);
    end;

    internal procedure SchedulePendingBulk(): Integer
    var
        WAmsg: Record "Whatsapp Message Queue";
        WAsetup: Record "Whatsapp Setup";
        ScheduledCount: Integer;
    begin
        ScheduledCount := 0;
        WAsetup.Get();
        if WAsetup."Dispatch Method" <> WAsetup."Dispatch Method"::"Task Scheduler" then
            exit(ScheduledCount);

        WAmsg.SetFilter("Message Status", '%1', WAmsg."Message Status"::Pending);
        WAmsg.SetFilter("Retry Count", '<=%1', WAsetup."Retry Attempts");
        WAmsg.SetFilter("Next Attempt At", '..%1|%2', CurrentDateTime(), 0DT);
        if WAmsg.FindSet() then
            repeat
                if ScheduleTask(WAmsg, 60 * 1000 + Random(3000), 'Dispatcher-Bulk') then
                    ScheduledCount += 1;
            until WAmsg.Next() = 0;

        exit(ScheduledCount);
    end;


    trigger onRun()

    begin
        ProcessMsgQueue()
    end;
}
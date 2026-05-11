namespace SarinAnalytics;

using System.Threading;


codeunit 51101 "WA Dispatcher"
{
    TableNo = "Job Queue Entry";
    procedure ProcessMsgQueue()
    var
        WAmsg: Record "Whatsapp Message Queue";
        SuccessfullySent: Integer;
        TotalAttempts: Integer;
        MaxAttemptsPerRun: Integer;
        WAsetup: Record "Whatsapp Setup";
        WAmgmt: Codeunit "Whatsapp Mgmt";
        CmpText: Text;
        ErrorText: Text;
        StatusTxt: Text;
        WAId: Text;
        WorkerId: Text[100];
        ShouldRetry: Boolean;
        RetryDelayMs: Integer;
        CurrentStamp: DateTime;
        StaleThresholdMs: Integer;
        RecoveredCount: Integer;

    begin
        SuccessfullySent := 0;
        TotalAttempts := 0;
        MaxAttemptsPerRun := 200;
        WorkerId := 'Dispatcher-JobQueue';
        WAsetup.Get();

        // --- Stale Processing Recovery ---
        // If the dispatcher (or a task) crashed after claiming a record, the record
        // is left in Processing with no worker to finish it. On the next dispatcher
        // run we scan for any Processing record whose Processing Started At is older
        // than the stale threshold and release it back to Pending so it gets retried.
        // ReleaseClaimToPending increments Retry Count, so exhausted records become
        // Failed automatically.
        StaleThresholdMs := GetStaleProcessingThresholdMs();
        RecoveredCount := 0;
        WAmsg.SetRange("Message Status", WAmsg."Message Status"::Processing);
        WAmsg.SetFilter("Processing Started At", '<%1', CurrentDateTime() - StaleThresholdMs);
        if WAmsg.FindSet() then
            repeat
                RetryDelayMs := WAmgmt.GetRetryDelayMs(WAmsg."Entry No.");
                if WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", 'Recovered from stale Processing state by Dispatcher.', RetryDelayMs) then begin
                    Logger.Log('Dispatcher: recovered stale Processing entry ' + Format(WAmsg."Entry No.") + '. Released back to Pending.');
                    RecoveredCount += 1;
                end else
                    Logger.Log('Dispatcher: stale entry ' + Format(WAmsg."Entry No.") + ' exhausted retries. Marked Failed.');
            until WAmsg.Next() = 0;

        // --- Main Send Loop ---
        // Re-query one entry at a time so each iteration works on a fresh, consistent
        // snapshot. A FindSet keyset would include entries whose eligibility may change
        // between iterations as Commits advance the clock.
        repeat
            CurrentStamp := CurrentDateTime();
            WAmsg.Reset();
            WAmsg.SetFilter("Message Status", '%1', WAmsg."Message Status"::Pending);
            WAmsg.SetFilter("Retry Count", '<=%1', WAsetup."Retry Attempts");
            WAmsg.SetFilter("Next Attempt At", '..%1|%2', CurrentStamp, 0DT);
            if not WAmsg.FindFirst() then
                exit;

            if WAmgmt.TryClaimForSend(WAmsg."Entry No.", WorkerId) then begin
                RetryDelayMs := WAmgmt.GetRetryDelayMs(WAmsg."Entry No.");
                if not WAmgmt.TryGetComponentsText(WAmsg."Entry No.", CmpText, ErrorText) then begin
                    ShouldRetry := WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", ErrorText, RetryDelayMs);
                    if ShouldRetry and (WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Task Scheduler") then
                        ScheduleTask(WAmsg, RetryDelayMs, 'Dispatcher-MissingComponents');
                end else begin
                    if WAmgmt.SafeSendMessageTypeIndividual(WAmsg."Reciepient Phone Number", WAmsg."Template Name", WAmsg."Language Code", CmpText, StatusTxt, WAId) then begin
                        WAmgmt.MarkSendSuccess(WAmsg."Entry No.", StatusTxt, WAId);
                        SuccessfullySent += 1;
                    end else begin
                        ShouldRetry := WAmgmt.ReleaseClaimToPending(WAmsg."Entry No.", StatusTxt, RetryDelayMs);
                        if ShouldRetry and (WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Task Scheduler") then
                            ScheduleTask(WAmsg, RetryDelayMs, 'Dispatcher-Retry');
                    end;
                end;
            end;

            TotalAttempts += 1;

        until (SuccessfullySent >= 100) or (TotalAttempts >= MaxAttemptsPerRun);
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
                // Entries already past due get a short delay so they fire quickly.
                // Entries with no prior attempt get the standard 60-second window.
                if (WAmsg."Next Attempt At" <> 0DT) and (WAmsg."Next Attempt At" <= CurrentDateTime()) then
                    ScheduleTask(WAmsg, 5000 + Random(1000), 'Dispatcher-Bulk')
                else
                    ScheduleTask(WAmsg, 60 * 1000 + Random(3000), 'Dispatcher-Bulk');
                ScheduledCount += 1;
            until WAmsg.Next() = 0;

        exit(ScheduledCount);
    end;


    local procedure GetStaleProcessingThresholdMs(): Integer
    begin
        // A normal send completes in seconds. 10 minutes gives more than enough
        // headroom for slow API responses before we consider a record orphaned.
        exit(10 * 60 * 1000);
    end;

    trigger onRun()
    begin
        ProcessMsgQueue()
    end;

    var
        Logger: Codeunit Logger;
}
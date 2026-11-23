namespace SarinAnalytics;

codeunit 51111 "WA Queue State Mgt"
{
    internal procedure TryClaimForSend(EntryNo: Integer; WorkerId: Text[100]): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        CurrentStamp: DateTime;
    begin
        CurrentStamp := CurrentDateTime();
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if MessageQueue."Message Status" <> MessageQueue."Message Status"::Pending then
            exit(false);

        if (MessageQueue."Next Attempt At" <> 0DT) and (MessageQueue."Next Attempt At" > CurrentStamp) then
            exit(false);

        MessageQueue."Message Status" := MessageQueue."Message Status"::Processing;
        MessageQueue."Processing Started At" := CurrentStamp;
        MessageQueue."Processing Worker Id" := CopyStr(WorkerId, 1, MaxStrLen(MessageQueue."Processing Worker Id"));
        MessageQueue."Last Attempt At" := CurrentStamp;
        MessageQueue."Attempt Count" += 1;
        MessageQueue."Scheduled At" := 0DT;
        MessageQueue."Scheduled By" := '';
        MessageQueue.Modify(true);
        Commit();
        exit(true);
    end;

    internal procedure MarkSendSuccess(EntryNo: Integer; StatusTxt: Text; WAId: Text)
    var
        MessageQueue: Record "WhatsApp Message Queue";
    begin
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit;

        if StatusTxt = 'accepted' then begin
            MessageQueue."Message Status" := MessageQueue."Message Status"::Sent;
            MessageQueue."Error Message" := '';
            MessageQueue."Last Error At" := 0DT;
            Logger.LogWithContext(
                'WhatsApp accepted send request ' + WAId + '. Status accepted is not delivery confirmation.',
                'Info',
                'WA Queue State Mgt.MarkSendSuccess',
                EntryNo,
                0,
                MessageQueue."Reference No.");
        end else
            if StatusTxt = 'held_for_quality_assessment' then begin
                MessageQueue."Message Status" := MessageQueue."Message Status"::"On Hold";
                MessageQueue."Error Message" := '';
                MessageQueue."Last Error At" := 0DT;
                Logger.LogWithContext(
                    'WhatsApp held send request ' + WAId + ' for quality assessment.',
                    'Warning',
                    'WA Queue State Mgt.MarkSendSuccess',
                    EntryNo,
                    0,
                    MessageQueue."Reference No.");
            end else begin
                MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;
                MessageQueue."Error Message" := CopyStr('Unexpected message_status "' + StatusTxt + '".', 1, MaxStrLen(MessageQueue."Error Message"));
                MessageQueue."Last Error At" := CurrentDateTime();
                Logger.LogWithContext(
                    MessageQueue."Error Message",
                    'Warning',
                    'WA Queue State Mgt.MarkSendSuccess',
                    EntryNo,
                    0,
                    MessageQueue."Reference No.");
            end;

        MessageQueue."WhatsApp Message ID" := CopyStr(WAId, 1, MaxStrLen(MessageQueue."WhatsApp Message ID"));
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';
        MessageQueue."Next Attempt At" := 0DT;
        MessageQueue.Modify(true);
        Commit();
    end;

    internal procedure MarkSendFailure(EntryNo: Integer; ErrorMessage: Text)
    var
        MessageQueue: Record "WhatsApp Message Queue";
    begin
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit;

        MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;
        MessageQueue."Error Message" := CopyStr(ErrorMessage, 1, MaxStrLen(MessageQueue."Error Message"));
        MessageQueue."Last Error At" := CurrentDateTime();
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';
        MessageQueue."Next Attempt At" := 0DT;
        MessageQueue.Modify(true);
        Logger.LogWithContext(
            'WhatsApp send marked Failed: ' + MessageQueue."Error Message",
            'Error',
            'WA Queue State Mgt.MarkSendFailure',
            EntryNo,
            0,
            MessageQueue."Reference No.");
        Commit();
    end;

    internal procedure ReleaseClaimToPending(EntryNo: Integer; ErrorMessage: Text; RetryDelayMs: Integer): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        RetrySetup: Record "WhatsApp Setup";
    begin
        RetrySetup.GetDefault(RetrySetup);
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if MessageQueue."Message Status" <> MessageQueue."Message Status"::Processing then
            exit(false);

        MessageQueue."Retry Count" += 1;
        MessageQueue."Error Message" := CopyStr(ErrorMessage, 1, MaxStrLen(MessageQueue."Error Message"));
        MessageQueue."Last Error At" := CurrentDateTime();
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';

        if MessageQueue."Retry Count" > RetrySetup."Retry Attempts" then begin
            MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;
            MessageQueue."Next Attempt At" := 0DT;
            MessageQueue."Scheduled At" := 0DT;
            MessageQueue."Scheduled By" := '';
            MessageQueue.Modify(true);
            Commit();
            exit(false);
        end;

        MessageQueue."Message Status" := MessageQueue."Message Status"::Pending;
        MessageQueue."Next Attempt At" := CurrentDateTime() + RetryDelayMs;
        MessageQueue."Scheduled At" := 0DT;
        MessageQueue."Scheduled By" := '';
        MessageQueue.Modify(true);
        Commit();
        exit(true);
    end;

    internal procedure TryGetComponentsText(EntryNo: Integer; var ComponentsText: Text; var ErrorText: Text): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        ComponentsInStream: InStream;
        LineText: Text;
    begin
        Clear(ComponentsText);
        Clear(ErrorText);
        if not MessageQueue.Get(EntryNo) then begin
            ErrorText := 'Queue entry does not exist.';
            exit(false);
        end;

        MessageQueue.CalcFields(Components);
        if not MessageQueue.Components.HasValue() then begin
            ErrorText := 'Components payload is empty.';
            exit(false);
        end;

        MessageQueue.Components.CreateInStream(ComponentsInStream, TextEncoding::UTF8);
        while not ComponentsInStream.EOS() do begin
            ComponentsInStream.ReadText(LineText);
            ComponentsText += LineText;
        end;
        ComponentsInStream.ResetPosition();
        exit(true);
    end;

    internal procedure TryScheduleTaskForQueue(EntryNo: Integer; DelayMs: Integer; ScheduledBy: Text): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        ScheduledStamp: DateTime;
        CurrentStamp: DateTime;
    begin
        CurrentStamp := CurrentDateTime();
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if MessageQueue."Message Status" <> MessageQueue."Message Status"::Pending then
            exit(false);

        ScheduledStamp := CurrentStamp + DelayMs;
        if (MessageQueue."Scheduled At" <> 0DT) and (MessageQueue."Scheduled At" > CurrentStamp) then
            exit(false);//TODO Make sure that current stamp and pending is not mismatched

        MessageQueue."Scheduled At" := ScheduledStamp;
        MessageQueue."Next Attempt At" := ScheduledStamp;
        MessageQueue."Scheduled By" := CopyStr(ScheduledBy, 1, MaxStrLen(MessageQueue."Scheduled By"));
        MessageQueue.Modify(true);
        Commit();
        exit(true);
    end;

    internal procedure ResetMessageForRetry(var MessageQueue: Record "WhatsApp Message Queue")
    begin
        MessageQueue.LockTable();
        if not MessageQueue.Get(MessageQueue."Entry No.") then
            Error('Queue entry %1 no longer exists.', MessageQueue."Entry No.");

        if MessageQueue."Message Status" = MessageQueue."Message Status"::Processing then
            Error('Message %1 is currently being processed by %2.', MessageQueue."Entry No.", MessageQueue."Processing Worker Id");

        if not (MessageQueue."Message Status" in [MessageQueue."Message Status"::Failed, MessageQueue."Message Status"::"On Hold"]) then
            Error('Reset is only allowed for Failed or On Hold messages.');

        MessageQueue."Retry Count" := 0;
        MessageQueue."Error Message" := '';
        MessageQueue."Last Error At" := 0DT;
        MessageQueue."Message Status" := MessageQueue."Message Status"::Pending;
        MessageQueue."Next Attempt At" := CurrentDateTime();
        MessageQueue."Scheduled At" := 0DT;
        MessageQueue."Scheduled By" := '';
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';
        MessageQueue.Modify(true);
        SchedulePendingIfTaskScheduler(MessageQueue."Entry No.");
    end;

    local procedure SchedulePendingIfTaskScheduler(EntryNo: Integer)
    var
        WhatsAppSetup: Record "WhatsApp Setup";
        MessageQueue: Record "WhatsApp Message Queue";
        NotBefore: DateTime;
    begin
        if not WhatsAppSetup.GetDefault(WhatsAppSetup) then
            exit;

        if WhatsAppSetup."Dispatch Method" <> WhatsAppSetup."Dispatch Method"::"Task Scheduler" then
            exit;

        if not MessageQueue.Get(EntryNo) then
            exit;

        if not TryScheduleTaskForQueue(EntryNo, 10000, 'Reset-Retry') then
            exit;

        NotBefore := CurrentDateTime() + 10000;
        TaskScheduler.CreateTask(Codeunit::"Send Taskscheduler", Codeunit::"Send Taskscheduler Err", true, CompanyName, NotBefore, MessageQueue.RecordId);
    end;

    internal procedure HandleUnhandledTaskSchedulerSendFailure(EntryNo: Integer; ErrorMessage: Text; RetryDelayMs: Integer; WorkerId: Text[100]): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        WhatsAppSetup: Record "WhatsApp Setup";
        NotBefore: DateTime;
    begin
        if ReleaseClaimToPending(EntryNo, ErrorMessage, RetryDelayMs) then begin
            if WhatsAppSetup.GetDefault(WhatsAppSetup) and (WhatsAppSetup."Dispatch Method" = WhatsAppSetup."Dispatch Method"::"Task Scheduler") then begin
                if not TryScheduleTaskForQueue(EntryNo, RetryDelayMs, WorkerId) then
                    exit(false);

                if not MessageQueue.Get(EntryNo) then
                    exit(false);

                NotBefore := CurrentDateTime() + RetryDelayMs;
                TaskScheduler.CreateTask(Codeunit::"Send Taskscheduler", Codeunit::"Send Taskscheduler Err", true, CompanyName, NotBefore, MessageQueue.RecordId);
            end;
            exit(true);
        end;

        if MessageQueue.Get(EntryNo) and (MessageQueue."Message Status" = MessageQueue."Message Status"::Processing) then
            MarkSendFailure(EntryNo, ErrorMessage);
        exit(false);
    end;

    internal procedure GetRetryDelayMs(EntryNo: Integer): Integer
    var
        MessageQueue: Record "WhatsApp Message Queue";
    begin
        if not MessageQueue.Get(EntryNo) then
            exit(30000);

        exit(CalculateRetryDelayMs(MessageQueue."Attempt Count"));
    end;

    internal procedure CalculateRetryDelayMs(AttemptCount: Integer): Integer
    var
        RetryDelayMs: Integer;
        MaxDelayMs: Integer;
        Iteration: Integer;
    begin
        RetryDelayMs := 30000;
        MaxDelayMs := 15 * 60 * 1000;
        if AttemptCount < 1 then
            exit(RetryDelayMs);

        for Iteration := 2 to AttemptCount do begin
            if RetryDelayMs >= MaxDelayMs then begin
                RetryDelayMs := MaxDelayMs;
                break;
            end;

            RetryDelayMs := RetryDelayMs * 2;
        end;

        if RetryDelayMs > MaxDelayMs then
            RetryDelayMs := MaxDelayMs;

        exit(RetryDelayMs + Random(3000));
    end;

    var
        Logger: Codeunit Logger;
}

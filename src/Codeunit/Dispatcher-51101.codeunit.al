namespace SarinAnalytics;
using System.Utilities;

codeunit 51101 "WA Dispatcher"
{
    procedure ProcessMsgQueue()
    var
        WAmsg: Record "Whatsapp Message Queue";
        RecordsProcessed: Integer;
        WAsetup: Record "Whatsapp Setup";
        WAmgmt: Codeunit "Whatsapp Mgmt";
        CmpText: Text;
        Instr: InStream;
        lineText: Text;
        StatusTxt: Text;
        WAId: Text;
    begin
        RecordsProcessed := 0;
        WAsetup.Get();

        WAmsg.SetFilter("Message Status", '%1', WAmsg."Message Status"::Pending);
        WAmsg.SetFilter("Retry Count", '<=%1', WAsetup."Retry Attempts");
        if WAmsg.FindSet() then begin
            repeat
                WAmsg.CalcFields(Components);
                if not WAmsg.Components.HasValue() then
                    exit;
                Clear(CmpText);
                WAmsg.Components.CreateInStream(Instr);
                while not Instr.EOS() do begin
                    Instr.ReadText(LineText);
                    CmpText += LineText;
                end;


                if WAmgmt.SendMessageTypeIndividual(WAmsg."Reciepient Phone Number", WAmsg."Template Name", WAmsg."Language Code", CmpText, StatusTxt, WAId) then begin
                    if (StatusTxt = 'accepted') then
                        WAmsg."Message Status" := WAmsg."Message Status"::Sent
                    else if StatusTxt = 'held_for_quality_assessment' then
                        WAmsg."Message Status" := WAmsg."Message Status"::"On Hold"
                    else
                        WAmsg."Message Status" := WAmsg."Message Status"::Failed;

                    RecordsProcessed += 1;
                    WAmsg."Whatsapp Message ID" := WaId;
                    WAmsg."Error Message" := '';
                    WAmsg.Modify();
                    Commit();

                end else begin
                    WAmsg."Retry Count" += 1;
                    WAmsg."Error Message" := CopyStr(StatusTxt, 1, MaxStrLen(WAmsg."Error Message"));
                    if WAmsg."Retry Count" > WAsetup."Retry Attempts" then
                        WAmsg."Message Status" := WAmsg."Message Status"::Failed;
                    WAmsg.Modify();
                    Commit();
                end;
                if RecordsProcessed >= 100 then
                    exit;

            until WAmsg.Next() = 0;
        end;
    end;



    internal procedure ScheduleTask(var WAmsg: Record "Whatsapp Message Queue"; Delayms: Integer)
    var
        NotBefore: DateTime;

    begin
        NotBefore := CurrentDateTime() + DelayMs;
        TaskScheduler.CreateTask(Codeunit::"Send Taskscheduler", Codeunit::"Send Taskscheduler Err", true, CompanyName, NotBefore, Wamsg.RecordId)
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
        if WAmsg.FindSet() then
            repeat
                ScheduleTask(WAmsg, 60 * 1000 + Random(3000));
                ScheduledCount += 1;
            until WAmsg.Next() = 0;

        exit(ScheduledCount);
    end;


    trigger onRun()

    begin
        ProcessMsgQueue()
    end;
}
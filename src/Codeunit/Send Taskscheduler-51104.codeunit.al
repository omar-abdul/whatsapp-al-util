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
        Instr: InStream;
        StatusTxt: Text;
        WAId: Text;
        LineText: Text;
    begin
        if WAmsg."Entry No." = 0 then
            exit;

        WAsetup.Get();
        if WAmsg."Message Status" <> WAmsg."Message Status"::Pending then
            exit;

        if WAmsg."Retry Count" > WAsetup."Retry Attempts" then begin
            WAmsg."Message Status" := WAmsg."Message Status"::Failed;
            WAmsg.Modify();
            Commit();
            exit;
        end;
        WAMsg.CalcFields(Components);
        if not WAMsg.Components.HasValue() then
            exit;

        WAmsg.Components.CreateInStream(Instr);
        Clear(CmpText);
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

            WAmsg."Whatsapp Message ID" := WaId;
            WAmsg."Error Message" := '';
            WAmsg.Modify();
            Commit();
        end else begin
            WAmsg."Retry Count" += 1;
            WAmsg."Error Message" := CopyStr(StatusTxt, 1, MaxStrLen(WAmsg."Error Message"));
            if WAmsg."Retry Count" <= WAsetup."Retry Attempts" then
                Dispatcher.ScheduleTask(WAmsg, 30000)
            else
                WAmsg."Message Status" := WAmsg."Message Status"::Failed;

            WAmsg.Modify();
            Commit();
        end;
    end;
}
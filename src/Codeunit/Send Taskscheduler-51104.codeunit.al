namespace SarinAnalytics;

codeunit 51104 "Send Taskscheduler"
{
    TableNo = "Whatsapp Message Queue";
    trigger OnRun()
    begin
        SendMessage(Rec)
    end;

    procedure SendMessage(var WAMsg: Record "Whatsapp Message Queue")
    var

        RecordsProcessed: Integer;
        WAsetup: Record "Whatsapp Setup";
        WAmgmt: Codeunit "Whatsapp Mgmt";
        CmpText: Text;
        Instr: InStream;
        StatusTxt: Text;
        WAId: Text;
    begin
        RecordsProcessed := 0;
        WAsetup.Get();

        WAmsg.SetFilter("Message Status", '%1', WAmsg."Message Status"::Pending);
        WAmsg.SetFilter("Retry Count", '<=%1', WAsetup."Retry Attempts");
        if WAmsg.FindSet() then begin
            repeat
                WAmsg.Components.CreateInStream(Instr);
                Instr.ReadText(CmpText);


                if WAmgmt.SendMessageTypeIndividual(WAmsg."Reciepient Phone Number", WAmsg."Template Name", WAmsg."Language Code", CmpText, StatusTxt, WAId) then begin
                    if (StatusTxt = 'accepted') then
                        WAmsg."Message Status" := WAmsg."Message Status"::Sent
                    else if StatusTxt = 'held_for_quality_assessment' then
                        WAmsg."Message Status" := WAmsg."Message Status"::"On Hold"
                    else
                        WAmsg."Message Status" := WAmsg."Message Status"::Failed;

                    RecordsProcessed += 1;
                    WAmsg."Whatsapp Message ID" := WaId;
                    WAmsg.Modify();
                    Commit();

                end;
                if RecordsProcessed >= 100 then
                    exit;

            until WAmsg.Next() = 0;

        end;
    end;
}
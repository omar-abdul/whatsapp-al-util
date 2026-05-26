namespace SarinAnalytics;

codeunit 51104 "Send Taskscheduler"
{
    TableNo = "WhatsApp Message Queue";
    trigger OnRun()
    begin
        SendMessage(Rec);
    end;

    procedure SendMessage(var WAMsg: Record "WhatsApp Message Queue")
    var
        QueueProcessor: Codeunit "WA Queue Processor";
        WorkerId: Text[100];
    begin
        if WAmsg."Entry No." = 0 then
            exit;

        WorkerId := 'TaskScheduler-Send';
        QueueProcessor.ProcessQueueEntry(WAmsg."Entry No.", WorkerId, 'TaskScheduler');
    end;
}
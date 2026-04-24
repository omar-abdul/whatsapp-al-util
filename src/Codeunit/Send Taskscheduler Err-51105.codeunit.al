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
        WASetup: Record "Whatsapp Setup";
        Dispatcher: Codeunit "WA Dispatcher";
    begin

        // Optional: reschedule if under retry limit
        if MessageQueue."Retry Count" >= WASetup."Retry Attempts" then
            Dispatcher.ScheduleTask(MessageQueue, 30000)
        else begin
            if not MessageQueue.Find() then
                exit;
            MessageQueue."Error Message" := CopyStr(GetLastErrorText(), 1, 250);
            MessageQueue.Modify(true);
            Commit();
        end;


    end;
}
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
        WASetup.Get();
        if not MessageQueue.Find() then
            exit;

        MessageQueue."Retry Count" += 1;
        MessageQueue."Error Message" := CopyStr(GetLastErrorText(), 1, MaxStrLen(MessageQueue."Error Message"));

        if MessageQueue."Retry Count" <= WASetup."Retry Attempts" then
            Dispatcher.ScheduleTask(MessageQueue, 30000)
        else
            MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;

        MessageQueue.Modify(true);
        Commit();


    end;
}
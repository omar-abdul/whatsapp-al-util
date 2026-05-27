namespace SarinAnalytics;

codeunit 51109 "Upload Staged Media Task Err"
{
    TableNo = "Wa Media Staging";
    trigger onRun()
    begin
        HandleFailure(Rec);
    end;

    local procedure HandleFailure(var MediaStaging: Record "Wa Media Staging")
    var
        WAMsg: Record "WhatsApp Message Queue";
        WhatsAppSetup: Record "WhatsApp Setup";
        QueueState: Codeunit "WA Queue State Mgt";
        ErrorText: Text;
        RetryDelayMs: Integer;
    begin
        if not MediaStaging.Get(MediaStaging."Entry No.") then
            exit;

        ErrorText := CopyStr(GetLastErrorText(), 1, 1024);
        Logger.LogWithContext('Upload staged media task failed: ' + ErrorText, 'Error', 'Upload Staged Media Task Err.HandleFailure', MediaStaging."Queue Entry No.", MediaStaging."Entry No.", MediaStaging."Reference No.");

        if WhatsAppSetup.GetDefault(WhatsAppSetup) and (MediaStaging."Upload Retry Count" < WhatsAppSetup."Retry Attempts") then begin
            MediaStaging."Upload Retry Count" += 1;
            MediaStaging.Status := MediaStaging.Status::Pending;
            MediaStaging.Modify(true);
            RetryDelayMs := 30000 + Random(3000);
            TaskScheduler.CreateTask(Codeunit::"Upload Staged Media Task", Codeunit::"Upload Staged Media Task Err", true, CompanyName, CurrentDateTime() + RetryDelayMs, MediaStaging.RecordId);
            Commit();
            exit;
        end;

        MediaStaging.Status := MediaStaging.Status::Failed;
        MediaStaging.Modify(true);

        if (MediaStaging."Queue Entry No." <> 0) and WAMsg.Get(MediaStaging."Queue Entry No.") then
            QueueState.MarkSendFailure(WAMsg."Entry No.", ErrorText);

        Commit();
    end;

    var
        Logger: Codeunit Logger;
}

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
        ErrorText: Text;
    begin
        ErrorText := CopyStr(GetLastErrorText(), 1, 1024);
        Logger.LogWithContext('Upload staged media task failed: ' + ErrorText, 'Error', 'Upload Staged Media Task Err.HandleFailure', 0, MediaStaging."Entry No.", MediaStaging."Reference No.");
        MediaStaging.Status := MediaStaging.Status::Failed;
        MediaStaging.Modify(true);

        if (MediaStaging."Queue Entry No." <> 0) and WAMsg.Get(MediaStaging."Queue Entry No.") then begin
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg."Next Attempt At" := 0DT;
            WAMsg.Modify(true);
        end;

        Commit();
    end;

    var
        Logger: Codeunit "Logger";
}
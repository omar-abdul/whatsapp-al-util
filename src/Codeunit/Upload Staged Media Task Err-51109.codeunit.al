namespace SarinAnalytics;

codeunit 51109 "Upload Staged Media Task Err"
{
    TableNo = "Wa Media Staging";
    trigger onRun()
    begin
        HandleFailure(Rec);
    end;

    local procedure HandleFailure(var MediaStaging: Record "Wa Media Staging")
    begin
        Logger.Log('Upload Staged Media Task Failed: ' + Format(MediaStaging."Entry No.") + GetLastErrorText());
        MediaStaging.Status := MediaStaging.Status::Failed;
        MediaStaging.Modify();
        Commit();
    end;

    var
        Logger: Codeunit "Logger";
}
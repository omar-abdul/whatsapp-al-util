namespace SarinAnalytics;

codeunit 51107 "Media Cleanup"
{
    trigger OnRun()
    begin
        CleanupOldMediaRecords();
    end;

    local procedure CleanupOldMediaRecords()
    var
        WAMedia: Record "Wa Media";
        Logger: Codeunit Logger;
        CutoffDate: DateTime;
        DeletedCount: Integer;
    begin
        CutoffDate := CreateDateTime(CalcDate('<-30D>', Today()), 000000T);

        WAMedia.SetFilter("Date Uploaded", '..%1', CutoffDate);
        DeletedCount := WAMedia.Count();
        if DeletedCount > 0 then begin
            WAMedia.DeleteAll(true);
            Logger.Log(StrSubstNo('Media cleanup completed. Deleted %1 record(s) older than %2.', DeletedCount, CutoffDate));
        end else
            Logger.Log('Media cleanup completed. No records older than 30 days found.');
    end;
}
namespace SarinAnalytics;

using System.Threading;

codeunit 51106 "Installation Event"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        MyAppInfo: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(MyAppInfo);
        if MyAppInfo.DataVersion = Version.Create(0, 0, 0, 0) then
            EnsureMediaCleanupJobQueue();
    end;

    local procedure EnsureMediaCleanupJobQueue()
    var
        JobQueueEntry: Record "Job Queue Entry";
    begin
        JobQueueEntry.SetRange("Object Type to Run", JobQueueEntry."Object Type to Run"::Codeunit);
        JobQueueEntry.SetRange("Object ID to Run", Codeunit::"Media Cleanup");

        if JobQueueEntry.FindFirst() then begin
            if JobQueueEntry.Status = JobQueueEntry.Status::"On Hold" then
                JobQueueEntry.SetStatus(JobQueueEntry.Status::Ready);
            exit;
        end;

        JobQueueEntry.Init();
        JobQueueEntry."Object Type to Run" := JobQueueEntry."Object Type to Run"::Codeunit;
        JobQueueEntry."Object ID to Run" := Codeunit::"Media Cleanup";
        JobQueueEntry.Description := 'WhatsApp Media Cleanup (Daily)';
        JobQueueEntry."Run on Mondays" := true;
        JobQueueEntry."Run on Tuesdays" := true;
        JobQueueEntry."Run on Wednesdays" := true;
        JobQueueEntry."Run on Thursdays" := true;
        JobQueueEntry."Run on Fridays" := true;
        JobQueueEntry."Run on Saturdays" := true;
        JobQueueEntry."Run on Sundays" := true;
        JobQueueEntry."No. of Minutes between Runs" := 24 * 60;
        JobQueueEntry.Insert(true);

        Codeunit.Run(Codeunit::"Job Queue - Enqueue", JobQueueEntry);
    end;
}
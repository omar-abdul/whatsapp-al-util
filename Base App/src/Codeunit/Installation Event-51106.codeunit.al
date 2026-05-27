namespace SarinAnalytics;

using System.Threading;

codeunit 51106 "Installation Event"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        // Keep install bootstrap idempotent and run on first install and upgrades.
        EnsureSetupRecord();
        EnsureMediaCleanupJobQueue();
        HandleJobQueueSetup();
    end;

    local procedure EnsureSetupRecord()
    var
        WhatsAppSetup: Record "WhatsApp Setup";
    begin
        if WhatsAppSetup.GetDefault(WhatsAppSetup) then
            exit;

        WhatsAppSetup.Init();
        WhatsAppSetup.Insert(true);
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
        // Give it an explicit ID before inserting
        JobQueueEntry.ID := CreateGuid();
        JobQueueEntry."Object Type to Run" := JobQueueEntry."Object Type to Run"::Codeunit;
        JobQueueEntry."Object ID to Run" := Codeunit::"Media Cleanup";
        JobQueueEntry.Description := 'WhatsApp Media Cleanup (Daily)';
        JobQueueEntry.Insert(true);
        // Define recurrence 
        JobQueueEntry."Run on Mondays" := true;
        JobQueueEntry."Run on Tuesdays" := true;
        JobQueueEntry."Run on Wednesdays" := true;
        JobQueueEntry."Run on Thursdays" := true;
        JobQueueEntry."Run on Fridays" := true;
        JobQueueEntry."Run on Saturdays" := true;
        JobQueueEntry."Run on Sundays" := true;
        JobQueueEntry.Validate("Recurring Job", true);

        // FIX: For daily jobs, DO NOT use Minutes between Runs. Just set a starting time.
        JobQueueEntry."Starting Time" := 020000T; // Runs every day at 2:00 AM
        JobQueueEntry."Earliest Start Date/Time" := CurrentDateTime;

        JobQueueEntry.Modify(true);

        Codeunit.Run(Codeunit::"Job Queue - Enqueue", JobQueueEntry);
    end;

    internal procedure HandleJobQueueSetup()
    var
        JobQueueEntry: Record "Job Queue Entry";
        WAsetup: Record "WhatsApp Setup";
    begin
        if not WAsetup.GetDefault(WAsetup) then
            exit;

        JobQueueEntry.SetRange("Object Type to Run", JobQueueEntry."Object Type to Run"::Codeunit);
        JobQueueEntry.SetRange("Object ID to Run", Codeunit::"WA Dispatcher");

        if JobQueueEntry.FindFirst() then begin
            if WAsetup."Dispatch Method" = WAsetup."Dispatch Method"::"Job Queue" then
                JobQueueEntry.SetStatus(JobQueueEntry.Status::"Ready")
            else
                JobQueueEntry.SetStatus(JobQueueEntry.Status::"On Hold");
        end else begin
            JobQueueEntry.Init();
            JobQueueEntry.ID := CreateGuid();
            JobQueueEntry."Object Type to Run" := JobQueueEntry."Object Type to Run"::Codeunit;
            JobQueueEntry."Object ID to Run" := Codeunit::"WA Dispatcher";
            JobQueueEntry.Description := 'WhatsApp Dispatcher ';

            // Set recurrence BEFORE calling Insert(true)
            JobQueueEntry."Run on Mondays" := true;
            JobQueueEntry."Run on Tuesdays" := true;
            JobQueueEntry."Run on Wednesdays" := true;
            JobQueueEntry."Run on Thursdays" := true;
            JobQueueEntry."Run on Fridays" := true;
            JobQueueEntry."Run on Saturdays" := true;
            JobQueueEntry."Run on Sundays" := true;
            JobQueueEntry."No. of Minutes between Runs" := 2;
            JobQueueEntry.Insert(true);
            JobQueueEntry.Validate("Recurring Job", true);
            JobQueueEntry.Validate("Starting Time", 000000T);
            JobQueueEntry.Validate("Maximum No. of Attempts to Run", 3);
            JobQueueEntry.Validate("Earliest Start Date/Time", CurrentDateTime);


            JobQueueEntry.Modify(true);

            // Start the Job Queue automatically
            Codeunit.Run(Codeunit::"Job Queue - Enqueue", JobQueueEntry);
        end;
    end;
}
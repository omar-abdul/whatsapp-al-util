namespace SarinAnalytics;


codeunit 51108 "Upload Staged Media Task"
{
    TableNo = "Wa Media Staging";
    trigger onRun()
    begin
        UploadMedia(Rec);
    end;

    local procedure UploadMedia(var MediaStaging: Record "Wa Media Staging")
    var
        WAMgmt: Codeunit "WhatsApp Mgmt";
        WASetup: Record "WhatsApp Setup";
        InStr: Instream;
        MediaId: Text;
        WAMsg: Record "WhatsApp Message Queue";
        Dispatcher: Codeunit "WA Dispatcher";
        ErrorText: Text;
        ReadyToSend: Boolean;
        Logger: Codeunit "Logger";
        UploadErrorText: Text;
        MediaMgt: Codeunit "WA Media Mgt";
        QueueState: Codeunit "WA Queue State Mgt";
    begin
        if MediaStaging.Status <> MediaStaging.Status::Pending then
            exit;

        MediaStaging.CalcFields(FileBlob);
        if not MediaStaging.FileBlob.HasValue() then
            Error('File Blob is not set.');

        if MediaStaging."Queue Entry No." = 0 then
            Error('Queue entry is not linked for media staging %1.', MediaStaging."Entry No.");

        MediaStaging.FileBlob.CreateInStream(InStr);
        if not WAMgmt.TryUploadFile(InStr, MediaStaging."File Extension", MediaStaging."Reference No.", MediaId, UploadErrorText) then
            Error(
                'Media upload failed for media staging %1: %2',
                MediaStaging."Entry No.",
                UploadErrorText);
        if MediaId <> '' then begin
            MediaStaging."Uploaded Media ID" := MediaId;
            MediaStaging.Status := MediaStaging.Status::Completed;
            MediaStaging.Modify(true);
            Commit();
        end;

        if not WAMsg.Get(MediaStaging."Queue Entry No.") then begin
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.LogWithContext(StrSubstNo('Media staging failed to get WA message queue entry %1.', MediaStaging."Queue Entry No."), 'Error', 'Upload Staged Media Task.UploadMedia', 0, MediaStaging."Entry No.", MediaStaging."Reference No.");
            Commit();
            exit;
        end;

        if not MediaMgt.ReplaceUploadedMediaInQueue(MediaStaging, MediaId, ReadyToSend, ErrorText) then begin
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            QueueState.MarkSendFailure(WAMsg."Entry No.", ErrorText);
            Logger.LogWithContext(ErrorText, 'Error', 'Upload Staged Media Task.UploadMedia', WAMsg."Entry No.", MediaStaging."Entry No.", MediaStaging."Reference No.");
            exit;
        end;

        if ReadyToSend then
            Logger.LogWithContext('No pending media uploads found. WA Message is ready to send.', 'Info', 'Upload Staged Media Task.UploadMedia', WAMsg."Entry No.", MediaStaging."Entry No.", MediaStaging."Reference No.");
        Commit();


        WASetup.Get();
        if ReadyToSend and (WASetup."Dispatch Method" = WASetup."Dispatch Method"::"Task Scheduler") then
            Dispatcher.ScheduleTask(WAMsg, 10000, 'MediaUpload-ReadyToSend');

    end;
}
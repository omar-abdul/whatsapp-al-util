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
        WAMgmt: Codeunit "Whatsapp Mgmt";
        WASetup: Record "Whatsapp Setup";
        InStr: Instream;
        MediaId: Text;
        WAMsg: Record "Whatsapp Message Queue";
        OutStr: OutStream;
        PayloadText: Text;
        LineText: Text;
        Dispatcher: Codeunit "WA Dispatcher";
        ErrorText: Text;
        MediaStag2: Record "Wa Media Staging";
        ReadyToSend: Boolean;
        Logger: Codeunit "Logger";
        UploadErrorText: Text;
        OriginalPayloadText: Text;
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

        WAMsg.LockTable();
        if not WAMsg.Get(MediaStaging."Queue Entry No.") then begin
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.log(StrSubstNo('Media staging %1 failed to get WA message queue entry %2.', MediaStaging."Entry No.", MediaStaging."Queue Entry No."));
            Commit();
            exit;
        end;
        if MediaId <> '' then begin
            MediaStaging."Uploaded Media ID" := MediaId;
            MediaStaging.Modify(true);
            Commit();
        end;

        WAMsg.CalcFields(Components);
        if not WAMsg.Components.HasValue() then begin
            ErrorText := 'Queue payload is empty.';
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg.Modify(true);
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.log(StrSubstNo('Queue payload is empty for media staging %1 and WA message queue entry %2.', MediaStaging."Entry No.", MediaStaging."Queue Entry No."));
            Commit();
            exit;
        end;

        Clear(OutStr);
        Clear(InStr);
        WAMsg.Components.CreateInStream(InStr, TextEncoding::UTF8);
        PayloadText := '';
        while not InStr.EOS() do begin
            InStr.ReadText(LineText);
            PayloadText += LineText;
        end;

        if (MediaStaging.Placeholder = '') then begin
            ErrorText := 'Placeholder is not set.';
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg.Modify(true);
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Commit();
            exit;
        end;
        if StrPos(PayloadText, MediaStaging.Placeholder) = 0 then begin
            ErrorText := 'Placeholder is not found in the payload.';
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg."Next Attempt At" := 0DT;
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.log(StrSubstNo('Placeholder is not found in the payload for media staging %1 and WA message queue entry %2.', MediaStaging."Entry No.", WAMsg."Entry No."));
            Commit();
            exit;
        end;

        OriginalPayloadText := PayloadText;
        PayloadText := PayloadText.Replace(MediaStaging.Placeholder, MediaId);

        if PayloadText = OriginalPayloadText then begin
            ErrorText := 'Payload was not changed during placeholder replacement.';
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg."Next Attempt At" := 0DT;
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.log(StrSubstNo('Payload was not changed during placeholder replacement for media staging %1 and WA message queue entry %2.', MediaStaging."Entry No.", WAMsg."Entry No."));
            Commit();
            exit;
        end;

        if StrPos(PayloadText, MediaStaging.Placeholder) > 0 then begin
            ErrorText := 'Placeholder is still present in the payload after replacement.';
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg."Next Attempt At" := 0DT;
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.log(StrSubstNo('Placeholder is still present in payload after replacement for media staging %1 and WA message queue entry %2.', MediaStaging."Entry No.", WAMsg."Entry No."));
            Commit();
            exit;
        end;

        if (StrPos(PayloadText, MediaId) = 0) then begin
            ErrorText := 'Media ID is not found in the payload.';
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg."Next Attempt At" := 0DT;
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Logger.log(StrSubstNo('Media ID is not found in the payload for media staging %1 and WA message queue entry %2.', MediaStaging."Entry No.", WAMsg."Entry No."));
            Commit();
            exit;
        end;
        Clear(WAMsg.Components);
        WAMsg.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(PayloadText);
        WAMsg.Modify(true);
        MediaStaging.Status := MediaStaging.Status::Completed;
        MediaStaging.Modify(true);

        MediaStag2.Reset();
        MediaStag2.SetRange("Queue Entry No.", WAMsg."Entry No.");
        MediaStag2.SetRange(Status, MediaStag2.Status::Failed);
        if not MediaStag2.IsEmpty() then begin
            ErrorText := StrSubstNo('One or more media uploads failed for queue entry %1.', WAMsg."Entry No.");
            WAMsg."Message Status" := WAMsg."Message Status"::Failed;
            WAMsg."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WAMsg."Error Message"));
            WAMsg."Last Error At" := CurrentDateTime();
            WAMsg."Next Attempt At" := 0DT;
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);
            Logger.log(StrSubstNo('One or more media uploads failed for queue entry %1.', WAMsg."Entry No."));
            Commit();
            exit;
        end;

        ReadyToSend := false;
        MediaStag2.Reset();
        MediaStag2.SetRange("Queue Entry No.", WAMsg."Entry No.");
        MediaStag2.SetRange(Status, MediaStag2.Status::Pending);
        if MediaStag2.IsEmpty() then begin
            WAMsg."Message Status" := WAMsg."Message Status"::Pending;
            WAMsg."Error Message" := '';
            WAMsg."Last Error At" := 0DT;
            WAMsg."Next Attempt At" := CurrentDateTime();
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);
            Logger.log(StrSubstNo('No pending media uploads found for queue entry %1. WA Message is ready to send.', WAMsg."Entry No."));
            ReadyToSend := true;
        end;
        Commit();


        WASetup.Get();
        if ReadyToSend and (WASetup."Dispatch Method" = WASetup."Dispatch Method"::"Task Scheduler") then
            Dispatcher.ScheduleTask(WAMsg, 10000, 'MediaUpload-ReadyToSend');

    end;
}
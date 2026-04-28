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
    begin
        if MediaStaging.Status <> MediaStaging.Status::Pending then
            exit;

        MediaStaging.CalcFields(FileBlob);
        if not MediaStaging.FileBlob.HasValue() then
            Error('File Blob is not set.');

        if MediaStaging."Queue Entry No." = 0 then
            Error('Queue entry is not linked for media staging %1.', MediaStaging."Entry No.");

        MediaStaging.FileBlob.CreateInStream(InStr);
        MediaId := WAMgmt.UploadFile(InStr, MediaStaging."File Extension", MediaStaging."Reference No.");
        if MediaId <> '' then begin
            if not WAMsg.Get(MediaStaging."Queue Entry No.") then begin
                MediaStaging.Status := MediaStaging.Status::Failed;
                MediaStaging.Modify(true);
                Commit();
                exit;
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

            PayloadText := PayloadText.Replace(MediaStaging.Placeholder, MediaId);
            Clear(WAMsg.Components);
            WAMsg.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(PayloadText);
            WAMsg."Message Status" := WAMsg."Message Status"::Pending;
            WAMsg."Error Message" := '';
            WAMsg."Last Error At" := 0DT;
            WAMsg."Next Attempt At" := CurrentDateTime();
            WAMsg."Scheduled At" := 0DT;
            WAMsg."Scheduled By" := '';
            WAMsg.Modify(true);

            MediaStaging.Status := MediaStaging.Status::Completed;
            MediaStaging.Modify(true);
            Commit();

            WASetup.Get();
            if WASetup."Dispatch Method" = WASetup."Dispatch Method"::"Task Scheduler" then
                Dispatcher.ScheduleTask(WAMsg, 10000, 'MediaUpload-ReadyToSend');
        end
        else begin
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify(true);
            Commit();
        end;




    end;
}
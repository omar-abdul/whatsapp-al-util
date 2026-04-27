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
        InStr: Instream;
        MediaId: Text;
        WAMsg: Record "Whatsapp Message Queue";
        OutStr: OutStream;
        PayloadText: Text;
        LineText: Text;
    begin
        MediaStaging.CalcFields(FileBlob);
        if not MediaStaging.FileBlob.HasValue() then
            Error('File Blob is not set.');

        MediaStaging.FileBlob.CreateInStream(InStr);
        MediaId := WAMgmt.UploadFile(InStr, MediaStaging."File Extension", MediaStaging."Reference No.");
        if MediaId <> '' then begin
            MediaStaging.Status := MediaStaging.Status::Completed;
            MediaStaging.Modify();
            Commit();
            WAMsg.SetRange("Reference No.", MediaStaging."Reference No.");
            WAMsg.SetRange("Message Status", "Message Status Type"::Incomplete);
            if WAMsg.FindLast() then begin
                Clear(OutStr);
                Clear(InStr);
                WAMsg.CalcFields(Components);
                if not WAMsg.Components.HasValue() then
                    exit;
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
                WAMsg."Message Status" := "Message Status Type"::Pending;
                WAMsg.Modify();
                commit();


            end



        end
        else begin
            MediaStaging.Status := MediaStaging.Status::Failed;
            MediaStaging.Modify();
            Commit();
        end;




    end;
}
namespace SarinAnalytics;

using System.Utilities;

codeunit 51100 "Whatsapp Mgmt"
{



    internal procedure SyncTemplates()
    begin
    end;

    procedure UploadFile(FileInstream: InStream; Ext: Text): Text
    var
        WhatsappSetup: Record "Whatsapp Setup";
        ResponseMessage: Text;
        ErrorMessage: Text;
        WhatsappLog: Record "Whatsapp Log";
    begin
        WhatsappSetup.Get();
        if UploadFileImp(FileInstream, WhatsappSetup."API URL", Ext, ResponseMessage, ErrorMessage) then begin
            WhatsappLog.Init();
            WhatsappLog."Log Message" := 'File Uploaded Successfully: ' + ResponseMessage;
            WhatsappLog."Log Date" := CurrentDateTime();
            WhatsappLog.Insert();
            exit(ResponseMessage);
        end else begin
            WhatsappLog.Init();
            WhatsappLog."Log Message" := 'File Uploaded Failed: ' + ErrorMessage;
            WhatsappLog."Log Date" := CurrentDateTime();
            WhatsappLog.Insert();
            Error(ErrorMessage);
        end;
    end;

    local procedure UploadFileImp(ContentToBeUploaded: InStream; Url: Text; Ext: Text; var ResMessage: Text; var ErrorMessage: Text): Boolean
    var
        Client: HttpClient;
        Content: HttpContent;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        MultiPartBody: TextBuilder;
        MultiPartBodyOutStream: OutStream;
        MultiPartBodyInStream: InStream;
        TempBlob: Codeunit "Temp Blob";
        Boundary: Text;
        ResponseMessage: Text;
        IsSuccessful: Boolean;
        HttpStatusCode: Integer;
        FileName: Text;
    begin

        TempBlob.CreateOutStream(MultiPartBodyOutStream);
        FileName := GenerateRandomString(10) + '.' + Ext;

        Boundary := CreateGuid();
        MultiPartBody.AppendLine('--' + Format(Boundary));
        MultiPartBody.AppendLine('Content-Disposition: form-data; name="messaging_product"');
        MultiPartBody.AppendLine();
        MultiPartBody.AppendLine('whatsapp');
        MultiPartBody.AppendLine();
        MultiPartBody.AppendLine('--' + Format(Boundary));
        MultiPartBody.AppendLine('Content-Disposition: form-data; name="file"; filename="' + FileName + '"');
        //add file Content-Type eg. image/jpeg, image/png. If not known, use application/octet-stream.
        MultiPartBody.AppendLine('Content-Type: application/octet-stream');
        MultiPartBody.AppendLine();
        MultiPartBodyOutStream.WriteText(MultiPartBody.ToText());

        CopyStream(MultiPartBodyOutStream, ContentToBeUploaded);

        MultiPartBody.Clear();
        MultiPartBody.AppendLine();
        MultiPartBody.AppendLine('--' + Format(Boundary) + '--');
        MultiPartBodyOutStream.WriteText(MultiPartBody.ToText());

        TempBlob.CreateInStream(MultiPartBodyInStream);
        Content.WriteFrom(MultiPartBodyInStream);

        Content.GetHeaders(Headers);
        if Headers.Contains('Content-Type') then
            Headers.Remove('Content-Type');
        Headers.Add('Content-Type', 'multipart/form-data; boundary="' + Format(Boundary) + '"');

        IsSuccessful := Client.Post(Url, Content, Response);

        if not IsSuccessful then begin
            // handle the error
            Response.Content().ReadAs(ResponseMessage);
            ErrorMessage := ResponseMessage;
            exit(false);
        end;

        if not Response.IsSuccessStatusCode() then begin
            HttpStatusCode := response.HttpStatusCode();
            // handle the error (depending on the HTTP status code)
            Response.Content().ReadAs(ResponseMessage);
            ErrorMessage := ResponseMessage;
            exit(false);
        end;
        Response.Content().ReadAs(ResponseMessage);
        ResMessage := ResponseMessage;
        exit(true);

    end;


    local procedure GenerateRandomString(Length: Integer): Text
    var
        Chars: Text;
        Result: Text;
        i: Integer;
    begin
        Chars := 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
        Randomize(); // <-- seed it

        for i := 1 to Length do
            Result += CopyStr(Chars, Random(StrLen(Chars)), 1);

        exit(Result);
    end;
}
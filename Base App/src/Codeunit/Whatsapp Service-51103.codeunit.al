namespace SarinAnalytics;

using System.Utilities;

codeunit 51103 "WhatsApp Service"
{
    internal procedure UploadFileImp(ContentToBeUploaded: InStream; ApiKey: SecretText; Url: Text; Ext: Text; var MediaId: Text; var ErrorMessage: Text): Boolean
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
        ContentType: Text;
        JsonObj: JsonObject;
        JsonTok: JsonToken;
        CrLf: Text[2];
    begin
        Crlf[1] := 13;
        Crlf[2] := 10;
        TempBlob.CreateOutStream(MultiPartBodyOutStream);
        FileName := GenerateRandomString(6) + '.' + Ext;

        Boundary := DelChr(CreateGuid(), '=', '{}');
        ContentType := GetMimeTypeByExtension(Ext);
        MultiPartBody.AppendLine('--' + Boundary);
        MultiPartBody.AppendLine('Content-Disposition: form-data; name="messaging_product"');
        MultiPartBody.AppendLine();
        MultiPartBody.AppendLine('whatsapp');
        MultiPartBody.AppendLine('--' + Boundary);
        MultiPartBody.AppendLine('Content-Disposition: form-data; name="file"; filename="' + FileName + '"');
        MultiPartBody.AppendLine('Content-Type: ' + ContentType);
        MultiPartBody.AppendLine();
        MultiPartBodyOutStream.WriteText(MultiPartBody.ToText());

        CopyStream(MultiPartBodyOutStream, ContentToBeUploaded);

        MultiPartBody.Clear();
        MultiPartBody.AppendLine();
        MultiPartBody.AppendLine('--' + Boundary + '--');
        MultiPartBodyOutStream.WriteText(MultiPartBody.ToText());

        TempBlob.CreateInStream(MultiPartBodyInStream);
        Content.WriteFrom(MultiPartBodyInStream);

        Content.GetHeaders(Headers);
        if Headers.Contains('Content-Type') then
            Headers.Remove('Content-Type');
        Headers.Add('Content-Type', 'multipart/form-data; boundary=' + Boundary);

        Headers := Client.DefaultRequestHeaders();
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', ApiKey));
        IsSuccessful := Client.Post(Url, Content, Response);

        if not IsSuccessful then begin
            ErrorMessage := 'Http Error: Failed to Call the API';
            exit(false);
        end;

        if not Response.IsSuccessStatusCode() then begin
            HttpStatusCode := response.HttpStatusCode();
            // handle the error (depending on the HTTP status code)
            Response.Content().ReadAs(ResponseMessage);
            ErrorMessage := ResponseMessage + CrLf + 'Http Status Code: ' + Format(HttpStatusCode) + CrLf + 'Reason Phrase: ' + Response.ReasonPhrase();
            exit(false);
        end;
        Response.Content().ReadAs(ResponseMessage);
        if not JsonObj.ReadFrom(ResponseMessage) then begin
            ErrorMessage := 'Invalid media upload response JSON.';
            exit(false);
        end;
        if not JsonObj.Get('id', JsonTok) then begin
            if JsonObj.Get('error', JsonTok) then
                ErrorMessage := Format(JsonTok)
            else
                ErrorMessage := CopyStr(ResponseMessage, 1, MaxStrLen(ErrorMessage));
            if ErrorMessage = '' then
                ErrorMessage := 'Media upload response did not include a media id.';
            exit(false);
        end;

        MediaId := JsonTok.AsValue().AsText();
        exit(true);

    end;


    local procedure GenerateRandomString(Length: Integer): Text
    var
        Chars: Text;
        Result: Text;
        i: Integer;
    begin
        Chars := 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';


        for i := 1 to Length do
            Result += CopyStr(Chars, Random(StrLen(Chars)), 1);

        exit(Result);
    end;


    internal procedure GetAllMessageTemplates(InitialUrl: Text; ApiKey: SecretText; var Templates: JsonArray; var ErrorMessage: Text): Boolean
    var
        NextUrl: Text;
        PageData: JsonArray;
        ItemToken: JsonToken;
    begin
        Clear(Templates);
        NextUrl := InitialUrl;
        repeat
            if not GetMessageTemplatesPage(NextUrl, ApiKey, PageData, NextUrl, ErrorMessage) then
                exit(false);

            foreach ItemToken in PageData do
                Templates.Add(ItemToken);
        until NextUrl = '';

        exit(true);
    end;

    local procedure GetMessageTemplatesPage(Url: Text; ApiKey: SecretText; var PageData: JsonArray; var NextUrl: Text; var ErrorMessage: Text): Boolean
    var
        Client: HttpClient;
        Content: HttpContent;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        ResponseMessage: Text;
        IsSuccessful: Boolean;
        HttpStatusCode: Integer;
        JsonObj: JsonObject;
        JsonTok: JsonToken;
        PagingObj: JsonObject;
        CrLf: Text[2];
    begin
        Clear(PageData);
        Clear(NextUrl);
        CrLf[1] := 13;
        CrLf[2] := 10;

        Content.GetHeaders(Headers);
        Headers.Remove('Content-Type');
        Headers.Add('Content-Type', 'application/json');
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', ApiKey));
        IsSuccessful := Client.Get(Url, Response);
        if not IsSuccessful then begin
            ErrorMessage := 'Http Error: Failed to Call the API';
            exit(false);
        end;

        if not Response.IsSuccessStatusCode() then begin
            Response.Content().ReadAs(ResponseMessage);
            HttpStatusCode := Response.HttpStatusCode();
            ErrorMessage := ResponseMessage + CrLf + 'Http Status Code: ' + Format(HttpStatusCode) + CrLf + 'Reason Phrase: ' + Response.ReasonPhrase();
            exit(false);
        end;

        Response.Content().ReadAs(ResponseMessage);
        if not JsonObj.ReadFrom(ResponseMessage) then begin
            ErrorMessage := 'Invalid template sync response JSON.';
            exit(false);
        end;

        if not JsonObj.Get('data', JsonTok) then begin
            ErrorMessage := 'No data found in the response';
            exit(false);
        end;

        if not JsonTok.IsArray() then begin
            ErrorMessage := 'Template sync response data field was not an array.';
            exit(false);
        end;

        PageData := JsonTok.AsArray();

        if JsonObj.Get('paging', JsonTok) and JsonTok.IsObject() then begin
            PagingObj := JsonTok.AsObject();
            if PagingObj.Get('next', JsonTok) and JsonTok.IsValue() then
                NextUrl := JsonTok.AsValue().AsText();
        end;

        exit(true);
    end;

    internal procedure GetTemplates(URL: Text; var Templates: JsonArray; ApiKey: SecretText; var ErrorMessage: Text): Boolean
    begin
        exit(GetAllMessageTemplates(URL, ApiKey, Templates, ErrorMessage));
    end;

    internal procedure SendTemplateMessageIndividualImp(URL: Text; Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ApiKey: SecretText; var ResponseMessage: Text; var ErrorMessage: Text): Boolean
    var
        Client: HttpClient;
        Content: HttpContent;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        IsSuccessful: Boolean;
        HttpStatusCode: Integer;
        RequestBody: JsonObject;
        LanguageObject: JsonObject;
        TemplateObject: JsonObject;
        ComponentsArray: JsonArray;

        RequestBodyText: Text;
    begin
        RequestBody.Add('messaging_product', 'whatsapp');
        RequestBody.Add('recipient_type', 'individual');
        RequestBody.Add('to', Reciepent);
        RequestBody.Add('type', 'template');

        TemplateObject.Add('name', TemplateName);
        LanguageObject.Add('code', LanguageCode);
        TemplateObject.Add('language', LanguageObject);
        if Components <> '' then begin
            if not ComponentsArray.ReadFrom(Components) then begin
                ErrorMessage := 'Invalid components JSON payload. Expected a JSON array.';
                exit(false);
            end;
            TemplateObject.Add('components', ComponentsArray);
        end;
        RequestBody.Add('template', TemplateObject);
        RequestBody.WriteTo(RequestBodyText);
        Content.WriteFrom(RequestBodyText);
        Content.GetHeaders(Headers);
        Headers.Remove('Content-Type');
        Headers.Add('Content-Type', 'application/json');
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', ApiKey));
        IsSuccessful := Client.Post(URL, Content, Response);
        if not IsSuccessful then begin
            ErrorMessage := 'Http Error: Failed to Call the API';
            exit(false);
        end;
        if not Response.IsSuccessStatusCode() then begin
            HttpStatusCode := response.HttpStatusCode();
            Response.Content().ReadAs(ResponseMessage);
            ErrorMessage := ApiError.FormatSendFailure(ResponseMessage, HttpStatusCode, Response.ReasonPhrase());
            exit(false);
        end;
        Response.Content().ReadAs(ResponseMessage);
        if ApiError.TryFormatGraphError(ResponseMessage, ErrorMessage) then
            exit(false);
        exit(true);

    end;

    internal procedure GetPhoneNumberHealth(Url: Text; ApiKey: SecretText; var ResponseBody: Text; var ErrorMessage: Text): Boolean
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        HttpStatusCode: Integer;
    begin
        Clear(ResponseBody);
        Clear(ErrorMessage);
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', ApiKey));
        if not Client.Get(Url, Response) then begin
            ErrorMessage := 'Http Error: Failed to call WhatsApp health status.';
            exit(false);
        end;

        Response.Content().ReadAs(ResponseBody);
        if Response.IsSuccessStatusCode() then
            exit(true);

        HttpStatusCode := Response.HttpStatusCode();
        ErrorMessage := ApiError.FormatSendFailure(ResponseBody, HttpStatusCode, Response.ReasonPhrase());
        exit(false);
    end;

    internal procedure GetMediaDownloadUrl(URL: Text; ApiKey: SecretText; var DownloadUrl: Text; var MimeType: Text; var ErrorMessage: Text): Boolean
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        IsSuccessful: Boolean;
        HttpStatusCode: Integer;
        ResponseMessage: Text;
        JsonObj: JsonObject;
        JsonTok: JsonToken;
        CrLf: Text[2];
    begin
        CrLf[1] := 13;
        CrLf[2] := 10;
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', ApiKey));
        IsSuccessful := Client.Get(URL, Response);
        if not IsSuccessful then begin
            ErrorMessage := 'Http Error: Failed to Call the API';
            exit(false);
        end;

        if not Response.IsSuccessStatusCode() then begin
            HttpStatusCode := Response.HttpStatusCode();
            Response.Content().ReadAs(ResponseMessage);
            ErrorMessage := ResponseMessage + CrLf + 'Http Status Code: ' + Format(HttpStatusCode) + CrLf + 'Reason Phrase: ' + Response.ReasonPhrase();
            exit(false);
        end;

        Response.Content().ReadAs(ResponseMessage);
        if not JsonObj.ReadFrom(ResponseMessage) then begin
            ErrorMessage := 'Invalid media metadata response.';
            exit(false);
        end;

        if not JsonObj.Get('url', JsonTok) then begin
            ErrorMessage := 'Media URL not found in response.';
            exit(false);
        end;
        DownloadUrl := JsonTok.AsValue().AsText();

        MimeType := '';
        if JsonObj.Get('mime_type', JsonTok) then
            MimeType := JsonTok.AsValue().AsText();

        exit(true);
    end;

    internal procedure DownloadMediaFile(URL: Text; ApiKey: SecretText; var TempBlob: Codeunit "Temp Blob"; var ErrorMessage: Text): Boolean
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        IsSuccessful: Boolean;
        HttpStatusCode: Integer;
        ResponseMessage: Text;
        ResponseInStream: InStream;
        TempOutStream: OutStream;
        CrLf: Text[2];
    begin
        CrLf[1] := 13;
        CrLf[2] := 10;
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', ApiKey));
        IsSuccessful := Client.Get(URL, Response);
        if not IsSuccessful then begin
            ErrorMessage := 'Http Error: Failed to download media';
            exit(false);
        end;

        if not Response.IsSuccessStatusCode() then begin
            HttpStatusCode := Response.HttpStatusCode();
            Response.Content().ReadAs(ResponseMessage);
            ErrorMessage := ResponseMessage + CrLf + 'Http Status Code: ' + Format(HttpStatusCode) + CrLf + 'Reason Phrase: ' + Response.ReasonPhrase();
            exit(false);
        end;

        Response.Content().ReadAs(ResponseInStream);
        TempBlob.CreateOutStream(TempOutStream);
        CopyStream(TempOutStream, ResponseInStream);
        exit(true);
    end;

    local procedure GetMimeTypeByExtension(FileExtension: Text): Text
    var
        NormalizedExtension: Text;
    begin
        NormalizedExtension := DelChr(LowerCase(FileExtension), '=', '. ');
        case NormalizedExtension of
            'pdf':
                exit('application/pdf');
            'jpg', 'jpeg':
                exit('image/jpeg');
            'png':
                exit('image/png');
            'gif':
                exit('image/gif');
            'webp':
                exit('image/webp');
            'mp4':
                exit('video/mp4');
            'mp3':
                exit('audio/mpeg');
            'ogg':
                exit('audio/ogg');
            'txt':
                exit('text/plain');
            'doc':
                exit('application/msword');
            'docx':
                exit('application/vnd.openxmlformats-officedocument.wordprocessingml.document');
            'xls':
                exit('application/vnd.ms-excel');
            'xlsx':
                exit('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        else
            exit('application/octet-stream');
        end;
    end;

    var
        ApiError: Codeunit "WA Api Error";
}
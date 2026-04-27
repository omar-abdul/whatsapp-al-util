namespace SarinAnalytics;

using System.Utilities;

codeunit 51100 "Whatsapp Mgmt"
{


    procedure InsertMessageQueue(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer): Boolean
    var
        WhatsappMessageQueue: Record "Whatsapp Message Queue";
        OutStr: OutStream;
        InStr: InStream;
        TempBlob: Codeunit "Temp Blob";

    begin

        WhatsappMessageQueue.Init();
        WhatsappMessageQueue."Reciepient Phone Number" := Reciepent;
        WhatsappMessageQueue."Template Name" := TemplateName;
        WhatsappMessageQueue."Language Code" := LanguageCode;
        WhatsappMessageQueue."Components".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Components);
        WhatsappMessageQueue."Message Status" := WhatsappMessageQueue."Message Status"::Pending;
        WhatsappMessageQueue."Date Created" := Today();
        WhatsappMessageQueue."Retry Count" := 0;
        WhatsappMessageQueue."Error Message" := '';
        WhatsappMessageQueue."Reference No." := ReferenceNo;
        WhatsappMessageQueue."Reference Type" := ReferenceType;
        WhatsappMessageQueue."Table No." := TableNo;
        WhatsappMessageQueue.Insert(true);


        exit(true);
    end;


    procedure InsertMessageQueue(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecId: RecordId): Boolean
    var
        WhatsappMessageQueue: Record "Whatsapp Message Queue";
        OutStr: OutStream;
        InStr: InStream;
        TempBlob: Codeunit "Temp Blob";

    begin

        WhatsappMessageQueue.Init();
        WhatsappMessageQueue."Reciepient Phone Number" := Reciepent;
        WhatsappMessageQueue."Template Name" := TemplateName;
        WhatsappMessageQueue."Language Code" := LanguageCode;
        WhatsappMessageQueue."Components".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Components);
        if not WithMedia then
            WhatsappMessageQueue."Message Status" := WhatsappMessageQueue."Message Status"::Pending
        else
            WhatsappMessageQueue."Message Status" := WhatsappMessageQueue."Message Status"::Incomplete;

        WhatsappMessageQueue."Date Created" := Today();
        WhatsappMessageQueue."Retry Count" := 0;
        WhatsappMessageQueue."Error Message" := '';
        WhatsappMessageQueue."Reference No." := ReferenceNo;
        WhatsappMessageQueue."Reference Type" := ReferenceType;
        WhatsappMessageQueue."Table No." := TableNo;
        WhatsappMessageQueue.Insert(true);

        if WithMedia then begin
            TaskScheduler.CreateTask(Codeunit::"Upload Staged Media Task", Codeunit::"Upload Staged Media Task Err", true, CompanyName, CurrentDateTime() + 5000, StagedMediaRecId);
            Logger.log('Message Queue inserted succesfully: ' + Format(WhatsappMessageQueue."Entry No."));
            Logger.log('Media task created');
        end;

        exit(true);
    end;



    procedure Send(WAmsg: Record "Whatsapp Message Queue")
    var
        Dispatcher: Codeunit "WA Dispatcher";
    begin
        WhatsappSetup.Get();
        if (WhatsappSetup."Dispatch Method" = WhatsappSetup."Dispatch Method"::"Task Scheduler") then
            Dispatcher.ScheduleTask(WAmsg, 10000)
        else
            // Job queue already initialization and running already handled on setup changed
            exit
    end;






    procedure SendMessageTypeIndividual(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text): Boolean
    var
        ResponseMessage: Text;
        ErrorMessage: Text;
        WhatsappMessageQueue: Record "Whatsapp Message Queue";
        URL: Text;
        ApiKey: SecretText;
        PhoneNumberID: Text[100];
        JsonObj: JsonObject;
        JsonTok: JsonToken;
        StatusTok: JsonToken;
        IdTok: JsonToken;

    begin
        WhatsappSetup.Get();
        WhatsappSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + PhoneNumberID + '/messages';
        WhatsappSetup.GetApiKey(ApiKey);

        if (Reciepent = '') or (TemplateName = '') or (LanguageCode = '') then begin
            Error('Reciepent, TemplateName and LanguageCode are required');
        end;
        Logger.Log('Sending Message to ' + Reciepent + ' with Template ' + TemplateName + ' and Language ' + LanguageCode);

        if WhatsappService.SendTemplateMessageIndividualImp(URL, Reciepent, TemplateName, LanguageCode, Components, ApiKey, ResponseMessage, ErrorMessage) then begin
            Logger.Log('Message Sent Successfully' + ResponseMessage);
            JsonObj.ReadFrom(ResponseMessage);
            if (JsonObj.get('messages', JsonTok)) then begin
                if JsonTok.AsArray().Get(0, JsonTok) then begin
                    JsonTok.AsObject().Get('message_status', StatusTok);
                    StatusResponse := StatusTok.AsValue().AsText();
                    JsonTok.AsObject().Get('id', IdTok);
                    WAId := IdTok.AsValue().AsText();
                end

            end;
            exit(true);

        end
        else begin
            Logger.Log('Message Sent Failed: ' + ErrorMessage);
            StatusResponse := CopyStr(ErrorMessage, 1, MaxStrLen(StatusResponse));
            WAId := '';
            exit(false);
        end;
    end;


    internal procedure SyncTemplates(): boolean
    var
        WhatsappTemplates: Record "Whatsapp Templates";
        WABusinessId: Text[100];
        URL: Text;
        Templates: JsonArray;
        ErrorMessage: Text;
        ApiKey: SecretText;

        JsonTok: JsonToken;
        JsnObject: JsonObject;
        TempToken: JsonToken;



    begin
        WhatsappSetup.get();
        WhatsappSetup.GetWhatsappBusinessID(WABusinessId);

        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + WABusinessId + '/message_templates?fields=id,name,language,category,status,parameter_format';
        WhatsappSetup.GetApiKey(ApiKey);
        Logger.Log('Starting to Sync Templates...');

        if WhatsappService.GetTemplates(URL, Templates, ApiKey, ErrorMessage) then begin
            WhatsappTemplates.DeleteAll();


            foreach JsonTok in Templates do begin
                JsnObject := JsonTok.AsObject();
                WhatsappTemplates.Init();
                JsnObject.Get('id', TempToken);
                WhatsappTemplates."Template ID" := TempToken.AsValue().AsText();
                JsnObject.Get('name', TempToken);
                WhatsappTemplates."Template Name" := TempToken.AsValue().AsText();
                JsnObject.Get('language', TempToken);
                WhatsappTemplates."Language Code" := TempToken.AsValue().AsText();
                JsnObject.Get('category', TempToken);
                WhatsappTemplates.Category := TempToken.AsValue().AsText();
                JsnObject.Get('status', TempToken);
                WhatsappTemplates.Status := TempToken.AsValue().AsText();
                JsnObject.Get('parameter_format', TempToken);
                WhatsappTemplates."Parameter Format" := TempToken.AsValue().AsText();
                WhatsappTemplates.Insert();
            end;
            Logger.Log('Templates Synced Successfully: ' + Format(Templates.Count()));
            exit(true);
        end else begin
            Logger.Log('Templates Sync Failed: ' + ErrorMessage);
            exit(false);
        end;


    end;

    procedure UploadFile(FileInstream: InStream; Ext: Text; ReferenceNo: Code[30]): Text
    var

        ErrorMessage: Text;
        URL: Text;
        PhoneNumberID: Text[100];

        MediaId: Text;
        ApiKey: SecretText;
        WAMedia: Record "Wa Media";
    begin

        WhatsappSetup.Get();
        WhatsappSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + PhoneNumberID + '/media';
        WhatsappSetup.GetApiKey(ApiKey);

        if WhatsappService.UploadFileImp(FileInstream, ApiKey, URL, Ext, MediaId, ErrorMessage) then begin
            Logger.Log('File Uploaded Successfully: ' + MediaId);
            WAMedia.Init();
            WAMedia."Media Id" := MediaId;
            WAMedia."Media Type" := Ext;
            WAMedia."Date Uploaded" := CurrentDateTime();
            WAMedia."Reference No." := ReferenceNo;

            WAMedia.Insert(true);


            exit(MediaId);
        end else begin
            Logger.Log('File Uploaded Failed: ' + ErrorMessage);
            Error(ErrorMessage);
        end;
    end;

    procedure DownloadMedia(MediaId: Text; MediaType: Text)
    var
        ErrorMessage: Text;
        MetadataUrl: Text;
        PhoneNumberID: Text[100];
        ApiKey: SecretText;
        DownloadUrl: Text;
        MimeType: Text;
        TempBlob: Codeunit "Temp Blob";
        FileInStream: InStream;
        FileName: Text;
        FileExtension: Text;
    begin
        if MediaId = '' then
            Error('Media Id is required.');

        WhatsappSetup.Get();
        WhatsappSetup.GetPhoneNumberID(PhoneNumberID);
        WhatsappSetup.GetApiKey(ApiKey);
        MetadataUrl := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + MediaId + '?phone_number_id=' + PhoneNumberID;

        if not WhatsappService.GetMediaDownloadUrl(MetadataUrl, ApiKey, DownloadUrl, MimeType, ErrorMessage) then
            Error(ErrorMessage);

        if not WhatsappService.DownloadMediaFile(DownloadUrl, ApiKey, TempBlob, ErrorMessage) then
            Error(ErrorMessage);

        TempBlob.CreateInStream(FileInStream);
        FileExtension := MediaType;
        if FileExtension = '' then
            FileExtension := 'bin';
        FileName := MediaId + '.' + FileExtension;
        DownloadFromStream(FileInStream, 'Download WhatsApp Media', '', '', FileName);
        Logger.Log('Media downloaded successfully. Media Id: ' + MediaId);
    end;



    procedure UploadMediaStaging(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text): RecordId;
    var
        WaMediaStaging: Record "Wa Media Staging";
        OutStream: OutStream;
    begin
        if Placeholder = '' then
            Placeholder := GenerateRandomPlaceholder();

        WaMediaStaging.Init();
        WaMediaStaging.Placeholder := Placeholder;
        WaMediaStaging.FileBlob.CreateOutStream(OutStream);
        CopyStream(OutStream, FileInstream);
        WaMediaStaging.Status := WaMediaStaging.Status::Pending;
        WaMediaStaging."Reference No." := ReferenceNo;
        WaMediaStaging."File Extension" := FileExt;
        WaMediaStaging.Insert(true);
        Logger.Log('Media Staging Inserted Successfully: ' + Format(WaMediaStaging."Entry No."));
        exit(WaMediaStaging.RecordId);
    end;

    procedure GenerateRandomPlaceholder(): Text
    var
        RandomToken: Text;
    begin
        RandomToken := DelChr(Format(CreateGuid()), '=', '{}-');
        exit('<placeholder>' + CopyStr(RandomToken, 1, 20) + '<placeholder>');
    end;

    var
        WhatsappService: Codeunit "Whatsapp Service";
        WhatsappSetup: Record "Whatsapp Setup";
        Logger: Codeunit Logger;

}
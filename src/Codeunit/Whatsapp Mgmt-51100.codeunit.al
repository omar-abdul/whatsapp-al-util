namespace SarinAnalytics;

using System.Utilities;

codeunit 51100 "Whatsapp Mgmt"
{


    procedure InsertMessageQueue(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text): Boolean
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
        WhatsappMessageQueue."Components".CreateOutStream(OutStr);
        OutStr.WriteText(Components);
        WhatsappMessageQueue."Message Status" := WhatsappMessageQueue."Message Status"::Pending;
        WhatsappMessageQueue."Date Created" := Today();
        WhatsappMessageQueue."Retry Count" := 0;
        WhatsappMessageQueue."Error Message" := '';
        WhatsappMessageQueue.Insert(true);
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

    begin
        WhatsappSetup.Get();
        WhatsappSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + PhoneNumberID + '/messages';
        WhatsappSetup.GetApiKey(ApiKey);




        if (Reciepent = '') or (TemplateName = '') or (LanguageCode = '') then begin
            Error('Reciepent, TemplateName and LanguageCode are required');
        end;
        Logger.Log('Sending Message to ' + Reciepent + ' with Template ' + TemplateName + ' and Language ' + LanguageCode);

        if WhatsappService.SendMessageIndividualImp(URL, Reciepent, TemplateName, LanguageCode, Components, ApiKey, ResponseMessage, ErrorMessage) then begin
            Logger.Log('Message Sent Successfully' + ResponseMessage);
            JsonObj.ReadFrom(ResponseMessage);
            if (JsonObj.get('messages', JsonTok)) then begin
                if JsonTok.AsArray().Get(0, JsonTok) then begin
                    StatusResponse := JsonTok.AsObject().Get('message_status', JsonTok).ToText();
                    WAId := JsonTok.AsObject().Get('id', JsonTok).ToText();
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



    begin
        WhatsappSetup.get();
        WhatsappSetup.GetWhatsappBusinessID(WABusinessId);

        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + WABusinessId + '/message_templates?fields=id,name,language,category,status,parameter_format';
        WhatsappSetup.GetApiKey(ApiKey);
        Logger.Log('Starting to Sync Templates...');

        if WhatsappService.GetTemplates(URL, Templates, ApiKey, ErrorMessage) then begin
            WhatsappTemplates.DeleteAll();


            foreach JsonTok in Templates do begin
                WhatsappTemplates.Init();
                WhatsappTemplates."Template ID" := JsonTok.AsObject().Get('id', JsonTok).ToText();
                WhatsappTemplates."Template Name" := JsonTok.AsObject().Get('name', JsonTok).ToText();
                WhatsappTemplates."Language Code" := JsonTok.AsObject().Get('language', JsonTok).ToText();
                WhatsappTemplates.Category := JsonTok.AsObject().Get('category', JsonTok).ToText();
                WhatsappTemplates.Status := JsonTok.AsObject().Get('status', JsonTok).ToText();
                WhatsappTemplates.Insert();
                Commit();
            end;
            Logger.Log('Templates Synced Successfully: ' + Format(Templates.Count()));
            exit(true);
        end else begin
            Logger.Log('Templates Sync Failed: ' + ErrorMessage);
            exit(false);
        end;


    end;

    procedure UploadFile(FileInstream: InStream; Ext: Text): Text
    var

        ErrorMessage: Text;
        URL: Text;
        PhoneNumberID: Text[100];

        MediaId: Text;
        ApiKey: SecretText;
    begin

        WhatsappSetup.Get();
        WhatsappSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + PhoneNumberID + '/media';
        WhatsappSetup.GetApiKey(ApiKey);

        if WhatsappService.UploadFileImp(FileInstream, ApiKey, URL, Ext, MediaId, ErrorMessage) then begin
            Logger.Log('File Uploaded Successfully: ' + MediaId);

            exit(MediaId);
        end else begin
            Logger.Log('File Uploaded Failed: ' + ErrorMessage);
            Error(ErrorMessage);
        end;
    end;

    var
        WhatsappService: Codeunit "Whatsapp Service";
        WhatsappSetup: Record "Whatsapp Setup";
        Logger: Codeunit Logger;

}
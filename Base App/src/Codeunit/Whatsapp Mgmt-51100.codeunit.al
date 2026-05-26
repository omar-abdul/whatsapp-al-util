namespace SarinAnalytics;

using System.Utilities;

codeunit 51100 "WhatsApp Mgmt"
{


    procedure QueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer): Boolean
    var
        StagedMediaRecIds: List of [RecordId];
    begin
        exit(QueueTemplateMessage(Recipient, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, false, StagedMediaRecIds));
    end;


    procedure QueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecId: RecordId): Boolean
    var
        StagedMediaRecIds: List of [RecordId];
    begin
        if WithMedia and (StagedMediaRecId.TableNo <> 0) then
            StagedMediaRecIds.Add(StagedMediaRecId);
        exit(QueueTemplateMessage(Recipient, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, WithMedia, StagedMediaRecIds));
    end;

    procedure QueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecIds: List of [RecordId]): Boolean
    var
        WhatsAppMessageQueue: Record "WhatsApp Message Queue";
        OutStr: OutStream;
        ErrorText: Text;

    begin
        if WithMedia and (StagedMediaRecIds.Count() = 0) then begin
            Logger.Log('Message queue insert skipped: at least one staged media record is required when WithMedia is true.');
            exit(false);
        end;


        WhatsAppMessageQueue.Init();
        WhatsAppMessageQueue."Recipient Phone Number" := Recipient;
        WhatsAppMessageQueue."Template Name" := TemplateName;
        WhatsAppMessageQueue."Language Code" := LanguageCode;
        WhatsAppMessageQueue."Components".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Components);
        if not WithMedia then
            WhatsAppMessageQueue."Message Status" := WhatsAppMessageQueue."Message Status"::Pending
        else
            WhatsAppMessageQueue."Message Status" := WhatsAppMessageQueue."Message Status"::Incomplete;

        WhatsAppMessageQueue."Date Created" := Today();
        WhatsAppMessageQueue."Retry Count" := 0;
        WhatsAppMessageQueue."Attempt Count" := 0;
        WhatsAppMessageQueue."Error Message" := '';
        WhatsAppMessageQueue."Last Error At" := 0DT;
        WhatsAppMessageQueue."Last Attempt At" := 0DT;
        WhatsAppMessageQueue."Processing Started At" := 0DT;
        WhatsAppMessageQueue."Processing Worker Id" := '';
        WhatsAppMessageQueue."Scheduled At" := 0DT;
        if WithMedia then
            WhatsAppMessageQueue."Next Attempt At" := 0DT
        else
            WhatsAppMessageQueue."Next Attempt At" := CurrentDateTime();
        WhatsAppMessageQueue."Scheduled By" := '';
        WhatsAppMessageQueue."Reference No." := ReferenceNo;
        WhatsAppMessageQueue."Reference Type" := ReferenceType;
        WhatsAppMessageQueue."Table No." := TableNo;
        WhatsAppMessageQueue.Insert(true);

        if WithMedia then begin
            if not TryLinkStagingToQueue(StagedMediaRecIds, WhatsAppMessageQueue."Entry No.", ErrorText) then begin
                WhatsAppMessageQueue."Message Status" := WhatsAppMessageQueue."Message Status"::Failed;
                WhatsAppMessageQueue."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WhatsAppMessageQueue."Error Message"));
                WhatsAppMessageQueue."Last Error At" := CurrentDateTime();
                WhatsAppMessageQueue."Next Attempt At" := 0DT;
                WhatsAppMessageQueue."Scheduled At" := 0DT;
                WhatsAppMessageQueue."Scheduled By" := '';
                WhatsAppMessageQueue.Modify(true);
                Logger.LogWithContext('Message queue insert failed while linking media: ' + ErrorText, 'Error', 'WhatsApp Mgmt.QueueTemplateMessage', WhatsAppMessageQueue."Entry No.", 0, ReferenceNo);
                exit(false);
            end;

            EnqueueStagedMediaTasks(StagedMediaRecIds);
            Logger.log('Media tasks created');
        end else
            ScheduleIfTaskScheduler(WhatsAppMessageQueue);
        Logger.LogWithContext('Message Queue inserted successfully: ' + Format(WhatsAppMessageQueue."Entry No."), 'Info', 'WhatsApp Mgmt.QueueTemplateMessage', WhatsAppMessageQueue."Entry No.", 0, ReferenceNo);

        exit(true);
    end;



    local procedure ScheduleIfTaskScheduler(WAmsg: Record "WhatsApp Message Queue")
    var
        Dispatcher: Codeunit "WA Dispatcher";
    begin
        WhatsAppSetup.Get();
        if (WhatsAppSetup."Dispatch Method" = WhatsAppSetup."Dispatch Method"::"Task Scheduler") then
            Dispatcher.ScheduleTask(WAmsg, 10000, 'Mgmt.Send')
        else
            // Job queue already initialization and running already handled on setup changed
            exit
    end;

    internal procedure SafeSendTemplateMessageIndividual(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text): Boolean
    begin
        Clear(StatusResponse);
        Clear(WAId);
        ClearLastError();

        if TrySendTemplateMessageIndividual(Recipient, TemplateName, LanguageCode, Components, StatusResponse, WAId) then
            exit(true);

        StatusResponse := CopyStr(GetLastErrorText(), 1, MaxStrLen(StatusResponse));
        WAId := '';
        exit(false);
    end;

    [TryFunction]
    local procedure TrySendTemplateMessageIndividual(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text)
    begin
        if not SendTemplateMessageIndividual(Recipient, TemplateName, LanguageCode, Components, StatusResponse, WAId) then
            Error(StatusResponse);
    end;



    procedure SendTemplateMessageIndividual(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text): Boolean
    var
        ResponseMessage: Text;
        ErrorMessage: Text;
        URL: Text;
        ApiKey: SecretText;
        PhoneNumberID: Text[100];

    begin
        SetupValidator.EnsureCanSendMessage();
        WhatsAppSetup.Get();
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsAppSetup."API URL" + '/' + WhatsAppSetup."API Version" + '/' + PhoneNumberID + '/messages';
        WhatsAppSetup.GetApiKey(ApiKey);

        if (Recipient = '') or (TemplateName = '') or (LanguageCode = '') then begin
            Error('Recipient, TemplateName and LanguageCode are required');
        end;
        Logger.LogWithContext('Sending message to ' + Recipient + ' with Template ' + TemplateName + ' and Language ' + LanguageCode, 'Info', 'WhatsApp Mgmt.SendTemplateMessageIndividual', 0, 0, '');

        if WhatsAppService.SendTemplateMessageIndividualImp(URL, Recipient, TemplateName, LanguageCode, Components, ApiKey, ResponseMessage, ErrorMessage) then begin
            Logger.LogWithContext('Message sent successfully: ' + ResponseMessage, 'Info', 'WhatsApp Mgmt.SendTemplateMessageIndividual', 0, 0, '');
            if not TryParseSendResponse(ResponseMessage, StatusResponse, WAId, ErrorMessage) then begin
                StatusResponse := CopyStr(ErrorMessage, 1, MaxStrLen(StatusResponse));
                WAId := '';
                exit(false);
            end;
            exit(true);

        end
        else begin
            Logger.LogWithContext('Message send failed: ' + ErrorMessage, 'Error', 'WhatsApp Mgmt.SendTemplateMessageIndividual', 0, 0, '');
            StatusResponse := CopyStr(ErrorMessage, 1, MaxStrLen(StatusResponse));
            WAId := '';
            exit(false);
        end;
    end;

    local procedure TryParseSendResponse(ResponseMessage: Text; var StatusResponse: Text; var WAId: Text; var ErrorMessage: Text): Boolean
    var
        JsonObj: JsonObject;
        MessagesTok: JsonToken;
        MessageTok: JsonToken;
        StatusTok: JsonToken;
        IdTok: JsonToken;
    begin
        Clear(StatusResponse);
        Clear(WAId);
        Clear(ErrorMessage);

        if not JsonObj.ReadFrom(ResponseMessage) then begin
            ErrorMessage := 'Invalid WhatsApp send response JSON.';
            exit(false);
        end;

        if not JsonObj.Get('messages', MessagesTok) then begin
            ErrorMessage := 'WhatsApp send response did not include messages.';
            exit(false);
        end;

        if not MessagesTok.IsArray() then begin
            ErrorMessage := 'WhatsApp send response messages field was not an array.';
            exit(false);
        end;

        if not MessagesTok.AsArray().Get(0, MessageTok) then begin
            ErrorMessage := 'WhatsApp send response messages array was empty.';
            exit(false);
        end;

        if not MessageTok.IsObject() then begin
            ErrorMessage := 'WhatsApp send response first message was not an object.';
            exit(false);
        end;

        if not MessageTok.AsObject().Get('message_status', StatusTok) then begin
            ErrorMessage := 'WhatsApp send response did not include message_status.';
            exit(false);
        end;

        if not MessageTok.AsObject().Get('id', IdTok) then begin
            ErrorMessage := 'WhatsApp send response did not include id.';
            exit(false);
        end;

        StatusResponse := StatusTok.AsValue().AsText();
        WAId := IdTok.AsValue().AsText();
        exit(true);
    end;


    procedure SyncTemplates(): boolean
    var
        ErrorText: Text;
    begin
        ClearLastError();

        if TrySyncTemplatesInternal() then
            exit(true);

        ErrorText := GetLastErrorText();
        Logger.LogWithContext('Templates sync failed: ' + ErrorText, 'Error', 'WhatsApp Mgmt.SyncTemplates', 0, 0, '');
        exit(false);
    end;

    [TryFunction]
    local procedure TrySyncTemplatesInternal()
    var
        WhatsAppTemplates: Record "WhatsApp Templates";
        TempTemplates: Record "WhatsApp Templates" temporary;
        WABusinessId: Text[100];
        URL: Text;
        Templates: JsonArray;
        ErrorMessage: Text;
        ApiKey: SecretText;
        JsonTok: JsonToken;
        JsnObject: JsonObject;
        TempToken: JsonToken;
    begin
        SetupValidator.EnsureCanSyncTemplates();
        WhatsAppSetup.get();
        WhatsAppSetup.GetWhatsAppBusinessID(WABusinessId);

        URL := WhatsAppSetup."API URL" + '/' + WhatsAppSetup."API Version" + '/' + WABusinessId + '/message_templates?fields=id,name,language,category,status,parameter_format';
        WhatsAppSetup.GetApiKey(ApiKey);
        Logger.LogWithContext('Starting to sync templates.', 'Info', 'WhatsApp Mgmt.SyncTemplates', 0, 0, '');

        if not WhatsAppService.GetTemplates(URL, Templates, ApiKey, ErrorMessage) then
            Error(ErrorMessage);

        // Parse every token into a temp record first.
        // Only wipe the live table once we know the full response is clean.
        TempTemplates.Reset();
        TempTemplates.DeleteAll();
        foreach JsonTok in Templates do begin
            JsnObject := JsonTok.AsObject();
            TempTemplates.Init();
            if not JsnObject.Get('id', TempToken) then
                Error('Template response item did not include id.');
            TempTemplates."Template ID" := TempToken.AsValue().AsText();
            if not JsnObject.Get('name', TempToken) then
                Error('Template response item did not include name.');
            TempTemplates."Template Name" := TempToken.AsValue().AsText();
            if not JsnObject.Get('language', TempToken) then
                Error('Template response item did not include language.');
            TempTemplates."Language Code" := TempToken.AsValue().AsText();
            if not JsnObject.Get('category', TempToken) then
                Error('Template response item did not include category.');
            TempTemplates.Category := TempToken.AsValue().AsText();
            if not JsnObject.Get('status', TempToken) then
                Error('Template response item did not include status.');
            TempTemplates.Status := TempToken.AsValue().AsText();
            if not JsnObject.Get('parameter_format', TempToken) then
                Error('Template response item did not include parameter_format.');
            TempTemplates."Parameter Format" := TempToken.AsValue().AsText();
            TempTemplates.Insert();
        end;

        // All tokens parsed cleanly — now swap into the live table.
        WhatsAppTemplates.DeleteAll();
        TempTemplates.Reset();
        if TempTemplates.FindSet() then
            repeat
                WhatsAppTemplates.Init();
                WhatsAppTemplates.TransferFields(TempTemplates);
                WhatsAppTemplates.Insert();
            until TempTemplates.Next() = 0;
        Logger.LogWithContext('Templates synced successfully: ' + Format(Templates.Count()), 'Info', 'WhatsApp Mgmt.SyncTemplates', 0, 0, '');
    end;


    procedure TryUploadFile(FileInstream: InStream; Ext: Text; ReferenceNo: Code[30]; var MediaId: Text; var ErrorText: Text): Boolean
    begin
        Clear(MediaId);
        Clear(ErrorText);
        ClearLastError();

        if TryUploadFileInternal(FileInstream, Ext, ReferenceNo, MediaId) then
            exit(true);

        ErrorText := GetLastErrorText();
        if ErrorText = '' then
            ErrorText := 'Unknown media upload failure.';

        Logger.LogWithContext('File upload failed: ' + ErrorText, 'Error', 'WhatsApp Mgmt.TryUploadFile', 0, 0, ReferenceNo);
        exit(false);
    end;

    [TryFunction]
    local procedure TryUploadFileInternal(FileInstream: InStream; Ext: Text; ReferenceNo: Code[30]; var MediaId: Text)
    var
        ErrorMessage: Text;
        URL: Text;
        PhoneNumberID: Text[100];
        ApiKey: SecretText;
        WAMedia: Record "Wa Media";
    begin
        MediaId := '';

        SetupValidator.EnsureCanUploadMedia();
        WhatsAppSetup.Get();
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsAppSetup."API URL" + '/' + WhatsAppSetup."API Version" + '/' + PhoneNumberID + '/media';
        WhatsAppSetup.GetApiKey(ApiKey);

        if not WhatsAppService.UploadFileImp(FileInstream, ApiKey, URL, Ext, MediaId, ErrorMessage) then
            Error(ErrorMessage);

        Logger.LogWithContext('File uploaded successfully: ' + MediaId, 'Info', 'WhatsApp Mgmt.TryUploadFile', 0, 0, ReferenceNo);
        WAMedia.Init();
        WAMedia."Media Id" := MediaId;
        WAMedia."Media Type" := Ext;
        WAMedia."Date Uploaded" := CurrentDateTime();
        WAMedia."Reference No." := ReferenceNo;
        WAMedia.Insert(true);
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

        SetupValidator.EnsureCanDownloadMedia();
        WhatsAppSetup.Get();
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        WhatsAppSetup.GetApiKey(ApiKey);
        MetadataUrl := WhatsAppSetup."API URL" + '/' + WhatsAppSetup."API Version" + '/' + MediaId + '?phone_number_id=' + PhoneNumberID;

        if not WhatsAppService.GetMediaDownloadUrl(MetadataUrl, ApiKey, DownloadUrl, MimeType, ErrorMessage) then
            Error(ErrorMessage);

        if not WhatsAppService.DownloadMediaFile(DownloadUrl, ApiKey, TempBlob, ErrorMessage) then
            Error(ErrorMessage);

        TempBlob.CreateInStream(FileInStream);
        FileExtension := MediaType;
        if FileExtension = '' then
            FileExtension := 'bin';
        FileName := MediaId + '.' + FileExtension;
        DownloadFromStream(FileInStream, 'Download WhatsApp Media', '', '', FileName);
        Logger.LogWithContext('Media downloaded successfully. Media Id: ' + MediaId, 'Info', 'WhatsApp Mgmt.DownloadMedia', 0, 0, '');
    end;



    procedure StageMedia(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text): RecordId;
    var
        StagedMediaRecId: RecordId;
        ErrorText: Text;
    begin
        if TryStageMedia(Placeholder, FileInstream, ReferenceNo, FileExt, StagedMediaRecId, ErrorText) then
            exit(StagedMediaRecId);

        Error(ErrorText);
    end;

    procedure TryStageMedia(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text; var StagedMediaRecId: RecordId; var ErrorText: Text): Boolean
    var
        WaMediaStaging: Record "Wa Media Staging";
        OutStream: OutStream;
    begin
        Clear(StagedMediaRecId);
        ErrorText := '';

        if Placeholder = '' then
            Placeholder := GenerateRandomPlaceholder();

        if ReferenceNo = '' then begin
            ErrorText := 'Reference No. is required when staging WhatsApp media.';
            Logger.Log(ErrorText);
            exit(false);
        end;

        if FileExt = '' then begin
            ErrorText := 'File Extension is required when staging WhatsApp media.';
            Logger.Log(ErrorText);
            exit(false);
        end;

        if FileInstream.EOS() then begin
            ErrorText := 'File stream is empty when staging WhatsApp media.';
            Logger.Log(ErrorText);
            exit(false);
        end;

        WaMediaStaging.Init();
        WaMediaStaging.Placeholder := Placeholder;
        WaMediaStaging.FileBlob.CreateOutStream(OutStream);
        CopyStream(OutStream, FileInstream);
        WaMediaStaging.Status := WaMediaStaging.Status::Pending;
        WaMediaStaging."Reference No." := ReferenceNo;
        WaMediaStaging."File Extension" := FileExt;
        WaMediaStaging.Insert(true);

        StagedMediaRecId := WaMediaStaging.RecordId;
        Logger.LogWithContext('Media staging inserted successfully: ' + Format(WaMediaStaging."Entry No."), 'Info', 'WhatsApp Mgmt.StageMedia', 0, WaMediaStaging."Entry No.", ReferenceNo);
        exit(true);
    end;

    procedure GenerateRandomPlaceholder(): Text
    var
        RandomToken: Text;
    begin
        RandomToken := DelChr(Format(CreateGuid()), '=', '{}-');
        exit('<staged-media-placeholder>' + CopyStr(RandomToken, 1, 20) + '<staged-media-placeholder>');
    end;


    local procedure TryLinkStagingToQueue(StagedMediaRecIds: List of [RecordId]; QueueEntryNo: Integer; var ErrorText: Text): Boolean
    var
        WaMediaStaging: Record "Wa Media Staging";
        StagedMediaRecId: RecordId;
    begin
        ErrorText := '';

        foreach StagedMediaRecId in StagedMediaRecIds do begin
            if StagedMediaRecId.TableNo <> Database::"Wa Media Staging" then begin
                ErrorText := StrSubstNo('Invalid staged media record type for queue entry %1. RecordId: %2.', QueueEntryNo, Format(StagedMediaRecId));
                Logger.Log(ErrorText);
                exit(false);
            end;

            if not WaMediaStaging.Get(StagedMediaRecId) then begin
                ErrorText := StrSubstNo('Staged media record %1 no longer exists for queue entry %2.', Format(StagedMediaRecId), QueueEntryNo);
                Logger.Log(ErrorText);
                exit(false);
            end;

            if WaMediaStaging.Status <> WaMediaStaging.Status::Pending then begin
                ErrorText := StrSubstNo('Staged media record %1 is not Pending. Current status: %2.', WaMediaStaging."Entry No.", Format(WaMediaStaging.Status));
                Logger.Log(ErrorText);
                exit(false);
            end;

            if (WaMediaStaging."Queue Entry No." <> 0) and (WaMediaStaging."Queue Entry No." <> QueueEntryNo) then begin
                ErrorText := StrSubstNo('Staged media record %1 is already linked to queue entry %2 and cannot be linked to queue entry %3.', WaMediaStaging."Entry No.", WaMediaStaging."Queue Entry No.", QueueEntryNo);
                Logger.Log(ErrorText);
                exit(false);
            end;
        end;

        foreach StagedMediaRecId in StagedMediaRecIds do begin
            WaMediaStaging.Get(StagedMediaRecId);
            WaMediaStaging."Queue Entry No." := QueueEntryNo;
            WaMediaStaging.Modify(true);
            Logger.Log('Staged media record ' + Format(WaMediaStaging."Entry No.") + ' linked to queue entry ' + Format(QueueEntryNo));
        end;

        exit(true);
    end;

    local procedure EnqueueStagedMediaTasks(StagedMediaRecIds: List of [RecordId])
    var
        StagedMediaRecId: RecordId;
    begin
        foreach StagedMediaRecId in StagedMediaRecIds do
            TaskScheduler.CreateTask(Codeunit::"Upload Staged Media Task", Codeunit::"Upload Staged Media Task Err", true, CompanyName, CurrentDateTime() + 5000, StagedMediaRecId);
    end;

    var
        WhatsAppService: Codeunit "WhatsApp Service";
        WhatsAppSetup: Record "WhatsApp Setup";
        Logger: Codeunit Logger;
        SetupValidator: Codeunit "WA Setup Validator";

}
namespace SarinAnalytics;

using System.Utilities;

codeunit 51100 "Whatsapp Mgmt"
{


    procedure InsertMessageQueue(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer): Boolean
    var
        WhatsappMessageQueue: Record "Whatsapp Message Queue";
        OutStr: OutStream;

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
        WhatsappMessageQueue."Attempt Count" := 0;
        WhatsappMessageQueue."Error Message" := '';
        WhatsappMessageQueue."Last Error At" := 0DT;
        WhatsappMessageQueue."Last Attempt At" := 0DT;
        WhatsappMessageQueue."Processing Started At" := 0DT;
        WhatsappMessageQueue."Processing Worker Id" := '';
        WhatsappMessageQueue."Scheduled At" := 0DT;
        WhatsappMessageQueue."Next Attempt At" := CurrentDateTime();
        WhatsappMessageQueue."Scheduled By" := '';
        WhatsappMessageQueue."Reference No." := ReferenceNo;
        WhatsappMessageQueue."Reference Type" := ReferenceType;
        WhatsappMessageQueue."Table No." := TableNo;
        WhatsappMessageQueue.Insert(true);
        Logger.log('Message Queue inserted succesfully: ' + Format(WhatsappMessageQueue."Entry No."));
        Send(WhatsappMessageQueue);


        exit(true);
    end;


    procedure InsertMessageQueue(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecId: RecordId): Boolean
    var
        StagedMediaRecIds: List of [RecordId];
    begin
        if WithMedia and (StagedMediaRecId.TableNo <> 0) then
            StagedMediaRecIds.Add(StagedMediaRecId);
        exit(InsertMessageQueue(Reciepent, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, WithMedia, StagedMediaRecIds));
    end;

    procedure InsertMessageQueue(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecIds: List of [RecordId]): Boolean
    var
        WhatsappMessageQueue: Record "Whatsapp Message Queue";
        OutStr: OutStream;
        ErrorText: Text;

    begin
        if WithMedia and (StagedMediaRecIds.Count() = 0) then begin
            Logger.Log('Message queue insert skipped: at least one staged media record is required when WithMedia is true.');
            exit(false);
        end;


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
        WhatsappMessageQueue."Attempt Count" := 0;
        WhatsappMessageQueue."Error Message" := '';
        WhatsappMessageQueue."Last Error At" := 0DT;
        WhatsappMessageQueue."Last Attempt At" := 0DT;
        WhatsappMessageQueue."Processing Started At" := 0DT;
        WhatsappMessageQueue."Processing Worker Id" := '';
        WhatsappMessageQueue."Scheduled At" := 0DT;
        if WithMedia then
            WhatsappMessageQueue."Next Attempt At" := 0DT
        else
            WhatsappMessageQueue."Next Attempt At" := CurrentDateTime();
        WhatsappMessageQueue."Scheduled By" := '';
        WhatsappMessageQueue."Reference No." := ReferenceNo;
        WhatsappMessageQueue."Reference Type" := ReferenceType;
        WhatsappMessageQueue."Table No." := TableNo;
        WhatsappMessageQueue.Insert(true);

        if WithMedia then begin
            if not TryLinkStagingToQueue(StagedMediaRecIds, WhatsappMessageQueue."Entry No.", ErrorText) then begin
                WhatsappMessageQueue."Message Status" := WhatsappMessageQueue."Message Status"::Failed;
                WhatsappMessageQueue."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(WhatsappMessageQueue."Error Message"));
                WhatsappMessageQueue."Last Error At" := CurrentDateTime();
                WhatsappMessageQueue."Next Attempt At" := 0DT;
                WhatsappMessageQueue."Scheduled At" := 0DT;
                WhatsappMessageQueue."Scheduled By" := '';
                WhatsappMessageQueue.Modify(true);
                Logger.Log('Message queue insert failed while linking media for queue entry ' + Format(WhatsappMessageQueue."Entry No.") + ': ' + ErrorText);
                exit(false);
            end;

            EnqueueStagedMediaTasks(StagedMediaRecIds);
            Logger.log('Media tasks created');
        end else
            Send(WhatsappMessageQueue);
        Logger.log('Message Queue inserted succesfully: ' + Format(WhatsappMessageQueue."Entry No."));

        exit(true);
    end;



    procedure Send(WAmsg: Record "Whatsapp Message Queue")
    var
        Dispatcher: Codeunit "WA Dispatcher";
    begin
        WhatsappSetup.Get();
        if (WhatsappSetup."Dispatch Method" = WhatsappSetup."Dispatch Method"::"Task Scheduler") then
            Dispatcher.ScheduleTask(WAmsg, 10000, 'Mgmt.Send')
        else
            // Job queue already initialization and running already handled on setup changed
            exit
    end;

    procedure TryClaimForSend(EntryNo: Integer; WorkerId: Text[100]): Boolean
    var
        MessageQueue: Record "Whatsapp Message Queue";
        CurrentStamp: DateTime;
    begin
        CurrentStamp := CurrentDateTime();
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if MessageQueue."Message Status" <> MessageQueue."Message Status"::Pending then
            exit(false);

        if (MessageQueue."Next Attempt At" <> 0DT) and (MessageQueue."Next Attempt At" > CurrentStamp) then
            exit(false);

        MessageQueue."Message Status" := MessageQueue."Message Status"::Processing;
        MessageQueue."Processing Started At" := CurrentStamp;
        MessageQueue."Processing Worker Id" := CopyStr(WorkerId, 1, MaxStrLen(MessageQueue."Processing Worker Id"));
        MessageQueue."Last Attempt At" := CurrentStamp;
        MessageQueue."Attempt Count" += 1;
        MessageQueue."Scheduled At" := 0DT;
        MessageQueue."Scheduled By" := '';
        MessageQueue.Modify(true);
        Commit();
        exit(true);
    end;

    procedure MarkSendSuccess(EntryNo: Integer; StatusTxt: Text; WAId: Text)
    var
        MessageQueue: Record "Whatsapp Message Queue";
    begin
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit;

        if StatusTxt = 'accepted' then
            MessageQueue."Message Status" := MessageQueue."Message Status"::Sent
        else
            if StatusTxt = 'held_for_quality_assessment' then
                MessageQueue."Message Status" := MessageQueue."Message Status"::"On Hold"
            else begin
                Logger.Log('MarkSendSuccess: unexpected message_status "' + StatusTxt + '" for entry ' + Format(EntryNo) + '. Marking as Failed.');
                MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;
            end;

        MessageQueue."Whatsapp Message ID" := CopyStr(WAId, 1, MaxStrLen(MessageQueue."Whatsapp Message ID"));
        MessageQueue."Error Message" := '';
        MessageQueue."Last Error At" := 0DT;
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';
        MessageQueue."Next Attempt At" := 0DT;
        MessageQueue.Modify(true);
        Commit();
    end;

    procedure MarkSendFailure(EntryNo: Integer; ErrorMessage: Text)
    var
        MessageQueue: Record "Whatsapp Message Queue";
    begin
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit;

        MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;
        MessageQueue."Error Message" := CopyStr(ErrorMessage, 1, MaxStrLen(MessageQueue."Error Message"));
        MessageQueue."Last Error At" := CurrentDateTime();
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';
        MessageQueue."Next Attempt At" := 0DT;
        MessageQueue.Modify(true);
        Commit();
    end;

    procedure ReleaseClaimToPending(EntryNo: Integer; ErrorMessage: Text; RetryDelayMs: Integer): Boolean
    var
        MessageQueue: Record "Whatsapp Message Queue";
        RetrySetup: Record "Whatsapp Setup";
    begin
        RetrySetup.Get();
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if MessageQueue."Message Status" <> MessageQueue."Message Status"::Processing then
            exit(false);

        MessageQueue."Retry Count" += 1;
        MessageQueue."Error Message" := CopyStr(ErrorMessage, 1, MaxStrLen(MessageQueue."Error Message"));
        MessageQueue."Last Error At" := CurrentDateTime();
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';

        if MessageQueue."Retry Count" > RetrySetup."Retry Attempts" then begin
            MessageQueue."Message Status" := MessageQueue."Message Status"::Failed;
            MessageQueue."Next Attempt At" := 0DT;
            MessageQueue."Scheduled At" := 0DT;
            MessageQueue."Scheduled By" := '';
            MessageQueue.Modify(true);
            Commit();
            exit(false);
        end;

        MessageQueue."Message Status" := MessageQueue."Message Status"::Pending;
        MessageQueue."Next Attempt At" := CurrentDateTime() + RetryDelayMs;
        MessageQueue."Scheduled At" := 0DT;
        MessageQueue."Scheduled By" := '';
        MessageQueue.Modify(true);
        Commit();
        exit(true);
    end;

    procedure TryGetComponentsText(EntryNo: Integer; var ComponentsText: Text; var ErrorText: Text): Boolean
    var
        MessageQueue: Record "Whatsapp Message Queue";
        ComponentsInStream: InStream;
        LineText: Text;
    begin
        Clear(ComponentsText);
        Clear(ErrorText);
        if not MessageQueue.Get(EntryNo) then begin
            ErrorText := 'Queue entry does not exist.';
            exit(false);
        end;

        MessageQueue.CalcFields(Components);
        if not MessageQueue.Components.HasValue() then begin
            ErrorText := 'Components payload is empty.';
            exit(false);
        end;

        MessageQueue.Components.CreateInStream(ComponentsInStream, TextEncoding::UTF8);
        while not ComponentsInStream.EOS() do begin
            ComponentsInStream.ReadText(LineText);
            ComponentsText += LineText;
        end;
        exit(true);
    end;

    procedure TryScheduleTaskForQueue(EntryNo: Integer; DelayMs: Integer; ScheduledBy: Text): Boolean
    var
        MessageQueue: Record "Whatsapp Message Queue";
        ScheduledStamp: DateTime;
        CurrentStamp: DateTime;
    begin
        CurrentStamp := CurrentDateTime();
        MessageQueue.LockTable();
        if not MessageQueue.Get(EntryNo) then
            exit(false);

        if MessageQueue."Message Status" <> MessageQueue."Message Status"::Pending then
            exit(false);

        ScheduledStamp := CurrentStamp + DelayMs;
        if (MessageQueue."Scheduled At" <> 0DT) and (MessageQueue."Scheduled At" > CurrentStamp) then
            exit(false);

        MessageQueue."Scheduled At" := ScheduledStamp;
        MessageQueue."Next Attempt At" := ScheduledStamp;
        MessageQueue."Scheduled By" := CopyStr(ScheduledBy, 1, MaxStrLen(MessageQueue."Scheduled By"));
        MessageQueue.Modify(true);
        Commit();
        exit(true);
    end;

    procedure ResetMessageForRetry(var MessageQueue: Record "Whatsapp Message Queue")
    begin
        MessageQueue.LockTable();
        if not MessageQueue.Get(MessageQueue."Entry No.") then
            Error('Queue entry %1 no longer exists.', MessageQueue."Entry No.");

        if MessageQueue."Message Status" = MessageQueue."Message Status"::Processing then
            Error('Message %1 is currently being processed by %2.', MessageQueue."Entry No.", MessageQueue."Processing Worker Id");

        if not (MessageQueue."Message Status" in [MessageQueue."Message Status"::Failed, MessageQueue."Message Status"::"On Hold"]) then
            Error('Reset is only allowed for Failed or On Hold messages.');

        MessageQueue."Retry Count" := 0;
        MessageQueue."Error Message" := '';
        MessageQueue."Last Error At" := 0DT;
        MessageQueue."Message Status" := MessageQueue."Message Status"::Pending;
        MessageQueue."Next Attempt At" := CurrentDateTime();
        MessageQueue."Scheduled At" := 0DT;
        MessageQueue."Scheduled By" := '';
        MessageQueue."Processing Started At" := 0DT;
        MessageQueue."Processing Worker Id" := '';
        MessageQueue.Modify(true);
    end;

    procedure HandleUnhandledTaskSchedulerSendFailure(EntryNo: Integer; ErrorMessage: Text; RetryDelayMs: Integer; WorkerId: Text[100]): Boolean
    var
        MessageQueue: Record "Whatsapp Message Queue";
        NotBefore: DateTime;
    begin
        if ReleaseClaimToPending(EntryNo, ErrorMessage, RetryDelayMs) then begin
            if WhatsappSetup.Get() and (WhatsappSetup."Dispatch Method" = WhatsappSetup."Dispatch Method"::"Task Scheduler") then begin
                if not TryScheduleTaskForQueue(EntryNo, RetryDelayMs, WorkerId) then
                    exit(false);

                if not MessageQueue.Get(EntryNo) then
                    exit(false);

                NotBefore := CurrentDateTime() + RetryDelayMs;
                TaskScheduler.CreateTask(Codeunit::"Send Taskscheduler", Codeunit::"Send Taskscheduler Err", true, CompanyName, NotBefore, MessageQueue.RecordId);
            end;
            exit(true);
        end;

        if MessageQueue.Get(EntryNo) and (MessageQueue."Message Status" = MessageQueue."Message Status"::Processing) then
            MarkSendFailure(EntryNo, ErrorMessage);
        exit(false);
    end;

    procedure GetRetryDelayMs(EntryNo: Integer): Integer
    var
        MessageQueue: Record "Whatsapp Message Queue";
    begin
        if not MessageQueue.Get(EntryNo) then
            exit(30000);

        exit(CalculateRetryDelayMs(MessageQueue."Attempt Count"));
    end;

    procedure SafeSendMessageTypeIndividual(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text): Boolean
    begin
        Clear(StatusResponse);
        Clear(WAId);
        ClearLastError();

        if TrySendMessageTypeIndividual(Reciepent, TemplateName, LanguageCode, Components, StatusResponse, WAId) then
            exit(true);

        StatusResponse := CopyStr(GetLastErrorText(), 1, MaxStrLen(StatusResponse));
        WAId := '';
        exit(false);
    end;

    [TryFunction]
    local procedure TrySendMessageTypeIndividual(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text)
    begin
        if not SendMessageTypeIndividual(Reciepent, TemplateName, LanguageCode, Components, StatusResponse, WAId) then
            Error(StatusResponse);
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
        ErrorText: Text;
    begin
        ClearLastError();

        if TrySyncTemplatesInternal() then
            exit(true);

        ErrorText := GetLastErrorText();
        Logger.Log('Templates Sync Failed: ' + ErrorText);
        exit(false);
    end;

    [TryFunction]
    local procedure TrySyncTemplatesInternal()
    var
        WhatsappTemplates: Record "Whatsapp Templates";
        TempTemplates: Record "Whatsapp Templates" temporary;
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

        if not WhatsappService.GetTemplates(URL, Templates, ApiKey, ErrorMessage) then
            Error(ErrorMessage);

        // Parse every token into a temp record first.
        // Only wipe the live table once we know the full response is clean.
        TempTemplates.Reset();
        TempTemplates.DeleteAll();
        foreach JsonTok in Templates do begin
            JsnObject := JsonTok.AsObject();
            TempTemplates.Init();
            JsnObject.Get('id', TempToken);
            TempTemplates."Template ID" := TempToken.AsValue().AsText();
            JsnObject.Get('name', TempToken);
            TempTemplates."Template Name" := TempToken.AsValue().AsText();
            JsnObject.Get('language', TempToken);
            TempTemplates."Language Code" := TempToken.AsValue().AsText();
            JsnObject.Get('category', TempToken);
            TempTemplates.Category := TempToken.AsValue().AsText();
            JsnObject.Get('status', TempToken);
            TempTemplates.Status := TempToken.AsValue().AsText();
            JsnObject.Get('parameter_format', TempToken);
            TempTemplates."Parameter Format" := TempToken.AsValue().AsText();
            TempTemplates.Insert();
        end;

        // All tokens parsed cleanly — now swap into the live table.
        WhatsappTemplates.DeleteAll();
        TempTemplates.Reset();
        if TempTemplates.FindSet() then
            repeat
                WhatsappTemplates.Init();
                WhatsappTemplates.TransferFields(TempTemplates);
                WhatsappTemplates.Insert();
            until TempTemplates.Next() = 0;
        Logger.Log('Templates Synced Successfully: ' + Format(Templates.Count()));
    end;

    procedure UploadFile(FileInstream: InStream; Ext: Text; ReferenceNo: Code[30]): Text
    var
        MediaId: Text;
        ErrorText: Text;
    begin
        if TryUploadFile(FileInstream, Ext, ReferenceNo, MediaId, ErrorText) then
            exit(MediaId);

        exit('');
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

        Logger.Log('File Uploaded Failed: ' + ErrorText);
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

        WhatsappSetup.Get();
        WhatsappSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsappSetup."API URL" + '/' + WhatsappSetup."API Version" + '/' + PhoneNumberID + '/media';
        WhatsappSetup.GetApiKey(ApiKey);

        if not WhatsappService.UploadFileImp(FileInstream, ApiKey, URL, Ext, MediaId, ErrorMessage) then
            Error(ErrorMessage);

        Logger.Log('File Uploaded Successfully: ' + MediaId);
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
        StagedMediaRecId: RecordId;
        ErrorText: Text;
    begin
        if TryUploadMediaStaging(Placeholder, FileInstream, ReferenceNo, FileExt, StagedMediaRecId, ErrorText) then
            exit(StagedMediaRecId);

        Error(ErrorText);
    end;

    procedure TryUploadMediaStaging(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text; var StagedMediaRecId: RecordId; var ErrorText: Text): Boolean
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
        Logger.Log('Media Staging Inserted Successfully: ' + Format(WaMediaStaging."Entry No."));
        exit(true);
    end;

    procedure GenerateRandomPlaceholder(): Text
    var
        RandomToken: Text;
    begin
        RandomToken := DelChr(Format(CreateGuid()), '=', '{}-');
        exit('<placeholder>' + CopyStr(RandomToken, 1, 20) + '<placeholder>');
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

    local procedure CalculateRetryDelayMs(AttemptCount: Integer): Integer
    var
        RetryDelayMs: Integer;
        MaxDelayMs: Integer;
        Iteration: Integer;
    begin
        // Bounded exponential backoff to avoid hot-loop retries on transient API issues.
        RetryDelayMs := 30000;
        MaxDelayMs := 15 * 60 * 1000;
        if AttemptCount < 1 then
            exit(RetryDelayMs);

        for Iteration := 2 to AttemptCount do begin
            if RetryDelayMs >= MaxDelayMs then begin
                RetryDelayMs := MaxDelayMs;
                break;
            end;

            RetryDelayMs := RetryDelayMs * 2;
        end;

        if RetryDelayMs > MaxDelayMs then
            RetryDelayMs := MaxDelayMs;

        // Add a small jitter to reduce synchronized retries.
        exit(RetryDelayMs + Random(3000));
    end;

    var
        WhatsappService: Codeunit "Whatsapp Service";
        WhatsappSetup: Record "Whatsapp Setup";
        Logger: Codeunit Logger;

}
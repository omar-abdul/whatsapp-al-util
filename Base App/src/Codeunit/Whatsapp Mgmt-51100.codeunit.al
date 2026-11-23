namespace SarinAnalytics;

using System.Utilities;

codeunit 51100 "WhatsApp Mgmt"
{
    /// <summary>
    /// Queues a WhatsApp template message without media in the WhatsApp message queue.
    /// </summary>
    /// <param name="Recipient">The recipient phone number.</param>
    /// <param name="TemplateName">The name of the WhatsApp template.</param>
    /// <param name="LanguageCode">The language code of the template.</param>
    /// <param name="Components">JSON components containing template parameter values.</param>
    /// <param name="ReferenceNo">A reference number to link the message to a specific source document.</param>
    /// <param name="ReferenceType">A text description or identifier of the source document type.</param>
    /// <param name="TableNo">The ID of the source table linked to the message.</param>
    /// <returns>True if the message was successfully queued, otherwise false.</returns>
    procedure QueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer): Boolean
    var
        StagedMediaRecIds: List of [RecordId];
    begin
        exit(QueueTemplateMessage(Recipient, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, false, StagedMediaRecIds));
    end;

    /// <summary>
    /// Queues a WhatsApp template message with a single staged media file in the WhatsApp message queue.
    /// </summary>
    /// <param name="Recipient">The recipient phone number.</param>
    /// <param name="TemplateName">The name of the WhatsApp template.</param>
    /// <param name="LanguageCode">The language code of the template.</param>
    /// <param name="Components">JSON components containing template parameter values.</param>
    /// <param name="ReferenceNo">A reference number to link the message to a specific source document.</param>
    /// <param name="ReferenceType">A text description or identifier of the source document type.</param>
    /// <param name="TableNo">The ID of the source table linked to the message.</param>
    /// <param name="withMedia">Indicates whether a media file is attached to this message.</param>
    /// <param name="StagedMediaRecId">The RecordId of the staged media file.</param>
    /// <returns>True if the message was successfully queued, otherwise false.</returns>
    procedure QueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecId: RecordId): Boolean
    var
        StagedMediaRecIds: List of [RecordId];
    begin
        if WithMedia and (StagedMediaRecId.TableNo <> 0) then
            StagedMediaRecIds.Add(StagedMediaRecId);
        exit(QueueTemplateMessage(Recipient, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, WithMedia, StagedMediaRecIds));
    end;

    /// <summary>
    /// Queues a WhatsApp template message with multiple staged media files in the WhatsApp message queue.
    /// </summary>
    /// <param name="Recipient">The recipient phone number.</param>
    /// <param name="TemplateName">The name of the WhatsApp template.</param>
    /// <param name="LanguageCode">The language code of the template.</param>
    /// <param name="Components">JSON components containing template parameter values.</param>
    /// <param name="ReferenceNo">A reference number to link the message to a specific source document.</param>
    /// <param name="ReferenceType">A text description or identifier of the source document type.</param>
    /// <param name="TableNo">The ID of the source table linked to the message.</param>
    /// <param name="withMedia">Indicates whether media files are attached to this message.</param>
    /// <param name="StagedMediaRecIds">A list of RecordIds representing multiple staged media files to attach.</param>
    /// <returns>True if the message was successfully queued, otherwise false.</returns>
    procedure QueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; withMedia: Boolean; StagedMediaRecIds: List of [RecordId]): Boolean
    var
        ErrorText: Text;
    begin
        ClearLastError();

        if TryQueueTemplateMessage(Recipient, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, WithMedia, StagedMediaRecIds) then
            exit(true);

        ErrorText := GetLastErrorText();
        if ErrorText = '' then
            ErrorText := 'Queue insert failed.';
        Logger.LogWithContext(ErrorText, 'Error', 'WhatsApp Mgmt.QueueTemplateMessage', 0, 0, ReferenceNo);
        exit(false);
    end;

    [TryFunction]
    local procedure TryQueueTemplateMessage(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; WithMedia: Boolean; StagedMediaRecIds: List of [RecordId])
    var
        WhatsAppMessageQueue: Record "WhatsApp Message Queue";
        OutStr: OutStream;
        ErrorText: Text;
    begin
        if WithMedia and (StagedMediaRecIds.Count() = 0) then
            Error('At least one staged media record is required when WithMedia is true.');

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
                Error(ErrorText);
            end;

            EnqueueStagedMediaTasks(StagedMediaRecIds);
        end else
            ScheduleIfTaskScheduler(WhatsAppMessageQueue);
    end;

    local procedure ScheduleIfTaskScheduler(WAmsg: Record "WhatsApp Message Queue")
    var
        Dispatcher: Codeunit "WA Dispatcher";
    begin
        if not WhatsAppSetup.GetDefault(WhatsAppSetup) then
            exit;

        if WhatsAppSetup."Dispatch Method" = WhatsAppSetup."Dispatch Method"::"Task Scheduler" then
            Dispatcher.ScheduleTask(WAmsg, 10000, 'Mgmt.Send');
    end;

    /// <summary>
    /// Sends a WhatsApp template message immediately and individually (bypassing the queue).
    /// </summary>
    /// <param name="Recipient">The recipient phone number.</param>
    /// <param name="TemplateName">The name of the WhatsApp template.</param>
    /// <param name="LanguageCode">The language code of the template.</param>
    /// <param name="Components">JSON components containing template parameter values.</param>
    /// <param name="StatusResponse">Outputs the status of the message if successful, or error details if unsuccessful.</param>
    /// <param name="WAId">Outputs the generated WhatsApp Message ID if successful.</param>
    /// <returns>True if the send operation succeeded and response was parsed correctly, otherwise false.</returns>
    procedure SendTemplateMessageIndividual(Recipient: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text): Boolean
    var
        ResponseMessage: Text;
        ErrorMessage: Text;
        URL: Text;
        HealthUrl: Text;
        HealthBody: Text;
        BlockReason: Text;
        ApiKey: SecretText;
        PhoneNumberID: Text[100];
        ApiError: Codeunit "WA Api Error";
    begin
        Clear(StatusResponse);
        Clear(WAId);

        SetupValidator.EnsureCanSendMessage();
        WhatsAppSetup.GetDefaultOrError(WhatsAppSetup);
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsAppSetup."API URL" + '/' + Format(WhatsAppSetup."API Version") + '/' + PhoneNumberID + '/messages';
        WhatsAppSetup.GetApiKey(ApiKey);
        if Recipient = '' then begin

            StatusResponse := 'Reciepnt is required';
            exit(false);
        end
        else if TemplateName = '' then begin

            StatusResponse := 'TEmplate name is requrired';
            exit(false);
        end
        else if LanguageCode = '' then begin

            StatusResponse := 'Language code required';
            exit(false);
        end;



        if (Recipient = '') or (TemplateName = '') or (LanguageCode = '') then begin
            StatusResponse := 'Recipient, TemplateName and LanguageCode are required';
            exit(false);
        end;

        HealthUrl := WhatsAppSetup."API URL" + '/' + Format(WhatsAppSetup."API Version") + '/' + PhoneNumberID + '?fields=health_status';
        if not WhatsAppService.GetPhoneNumberHealth(HealthUrl, ApiKey, HealthBody, ErrorMessage) then
            Logger.LogWithContext(
                'WhatsApp health check could not be read. Send will continue. ' + ErrorMessage,
                'Warning',
                'WhatsApp Mgmt.SendTemplateMessageIndividual',
                0,
                0,
                '')
        else
            if ApiError.HealthStatusBlocksSending(HealthBody, BlockReason) then begin
                StatusResponse := CopyStr(BlockReason, 1, MaxStrLen(StatusResponse));
                Logger.LogWithContext(
                    'WhatsApp send blocked: ' + StatusResponse,
                    'Error',
                    'WhatsApp Mgmt.SendTemplateMessageIndividual',
                    0,
                    0,
                    '');
                exit(false);
            end;

        if WhatsAppService.SendTemplateMessageIndividualImp(URL, Recipient, TemplateName, LanguageCode, Components, ApiKey, ResponseMessage, ErrorMessage) then begin
            if not TryParseSendResponse(ResponseMessage, StatusResponse, WAId, ErrorMessage) then begin
                StatusResponse := CopyStr(ErrorMessage, 1, MaxStrLen(StatusResponse));
                Logger.LogWithContext(
                    'WhatsApp send rejected: ' + StatusResponse,
                    'Error',
                    'WhatsApp Mgmt.SendTemplateMessageIndividual',
                    0,
                    0,
                    '');
                exit(false);
            end;
            exit(true);
        end;

        StatusResponse := CopyStr(ErrorMessage, 1, MaxStrLen(StatusResponse));
        Logger.LogWithContext(
            'WhatsApp send rejected: ' + StatusResponse,
            'Error',
            'WhatsApp Mgmt.SendTemplateMessageIndividual',
            0,
            0,
            '');
        exit(false);
    end;

    [TryFunction]
    local procedure TryParseSendResponse(ResponseMessage: Text; var StatusResponse: Text; var WAId: Text; var ErrorMessage: Text)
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
            Error(ErrorMessage)
        end;

        if not JsonObj.Get('messages', MessagesTok) or not MessagesTok.IsArray() then begin
            ErrorMessage := 'WhatsApp send response did not include a messages array.';
            Error(ErrorMessage)
        end;

        if not MessagesTok.AsArray().Get(0, MessageTok) or not MessageTok.IsObject() then begin
            ErrorMessage := 'WhatsApp send response messages array was empty.';
            Error(ErrorMessage)
        end;

        if not MessageTok.AsObject().Get('message_status', StatusTok) then begin
            ErrorMessage := 'WhatsApp send response did not include message_status.';
            Error(ErrorMessage)
        end;

        if not MessageTok.AsObject().Get('id', IdTok) then begin
            ErrorMessage := 'WhatsApp send response did not include id.';
            Error(ErrorMessage)
        end;

        StatusResponse := StatusTok.AsValue().AsText();
        WAId := IdTok.AsValue().AsText();
        exit;
    end;

    /// <summary>
    /// Syncs WhatsApp message templates from the WhatsApp Business platform to local database.
    /// </summary>
    /// <returns>True if synchronization succeeded without error, otherwise false.</returns>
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
        WhatsAppSetup.GetDefaultOrError(WhatsAppSetup);
        WhatsAppSetup.GetWhatsAppBusinessID(WABusinessId);

        URL := WhatsAppSetup."API URL" + '/' + Format(WhatsAppSetup."API Version") + '/' + WABusinessId +
            '/message_templates?fields=id,name,language,category,status,parameter_format&limit=100';
        WhatsAppSetup.GetApiKey(ApiKey);

        if not WhatsAppService.GetAllMessageTemplates(URL, ApiKey, Templates, ErrorMessage) then
            Error(ErrorMessage);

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

        WhatsAppTemplates.DeleteAll();
        TempTemplates.Reset();
        if TempTemplates.FindSet() then
            repeat
                WhatsAppTemplates.Init();
                WhatsAppTemplates.TransferFields(TempTemplates);
                WhatsAppTemplates.Insert();
            until TempTemplates.Next() = 0;

        Logger.LogWithContext('Templates synced: ' + Format(Templates.Count()), 'Info', 'WhatsApp Mgmt.SyncTemplates', 0, 0, '');
    end;

    /// <summary>
    /// Attempts to immediately upload a file stream to WhatsApp media server and registers it in Wa Media.
    /// </summary>
    /// <param name="FileInstream">The stream containing the media file to upload.</param>
    /// <param name="Ext">The file extension / media type.</param>
    /// <param name="ReferenceNo">The reference number connected with the uploaded media.</param>
    /// <param name="MediaId">Outputs the unique media ID returned by WhatsApp upon success.</param>
    /// <param name="ErrorText">Outputs the error message if upload fails.</param>
    /// <returns>True if upload succeeded, otherwise false.</returns>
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
        WhatsAppSetup.GetDefaultOrError(WhatsAppSetup);
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        URL := WhatsAppSetup."API URL" + '/' + Format(WhatsAppSetup."API Version") + '/' + PhoneNumberID + '/media';
        WhatsAppSetup.GetApiKey(ApiKey);

        if not WhatsAppService.UploadFileImp(FileInstream, ApiKey, URL, Ext, MediaId, ErrorMessage) then
            Error(ErrorMessage);

        WAMedia.Init();
        WAMedia."Media Id" := MediaId;
        WAMedia."Media Type" := Ext;
        WAMedia."Date Uploaded" := CurrentDateTime();
        WAMedia."Reference No." := ReferenceNo;
        WAMedia.Insert(true);
    end;

    /// <summary>
    /// Downloads media from the WhatsApp server using the media ID and initiates a client-side file download.
    /// </summary>
    /// <param name="MediaId">The ID of the media on the WhatsApp server.</param>
    /// <param name="MediaType">The file extension or type to be appended to the downloaded file.</param>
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
        WhatsAppSetup.GetDefaultOrError(WhatsAppSetup);
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        WhatsAppSetup.GetApiKey(ApiKey);
        MetadataUrl := WhatsAppSetup."API URL" + '/' + Format(WhatsAppSetup."API Version") + '/' + MediaId + '?phone_number_id=' + PhoneNumberID;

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
    end;

    // procedure StageMedia(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text): RecordId
    // var
    //     StagedMediaRecId: RecordId;
    //     ErrorText: Text;
    // begin
    //     if TryStageMedia(Placeholder, FileInstream, ReferenceNo, FileExt, StagedMediaRecId, ErrorText) then
    //         exit(StagedMediaRecId);

    //     exit(StagedMediaRecId);
    // end;

    /// <summary>
    /// Validates conditions and saves media file into database staging before actual queue delivery and upload task run.
    /// </summary>
    /// <param name="Placeholder">The placeholder text identifying this media file inside the message body. Generates random placeholder if empty.</param>
    /// <param name="FileInstream">The stream containing the media file to stage.</param>
    /// <param name="ReferenceNo">The reference number connected with the staged media.</param>
    /// <param name="FileExt">The media file extension.</param>
    /// <param name="StagedMediaRecId">Outputs the RecordId of the newly created media staging entry.</param>
    /// <param name="ErrorText">Outputs error reason if staging fails.</param>
    /// <returns>True if the file was correctly staged, code returns false if invalid input parameters.</returns>
    procedure TryStageMedia(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text; var StagedMediaRecId: RecordId; var ErrorText: Text): Boolean
    var
        WaMediaStaging: Record "Wa Media Staging";
        OutStream: OutStream;
    begin
        Clear(StagedMediaRecId);
        Clear(ErrorText);
        ClearLastError();
        if Placeholder = '' then
            Placeholder := GenerateRandomPlaceholder();

        if ReferenceNo = '' then
            ErrorText := 'Reference No. is required when staging WhatsApp media.';

        if FileExt = '' then
            ErrorText := 'File Extension is required when staging WhatsApp media.';

        if FileInstream.EOS() then
            ErrorText := 'File stream is empty when staging WhatsApp media.';

        WaMediaStaging.Init();
        WaMediaStaging.Placeholder := Placeholder;
        WaMediaStaging.FileBlob.CreateOutStream(OutStream);
        CopyStream(OutStream, FileInstream);
        WaMediaStaging.Status := WaMediaStaging.Status::Pending;
        WaMediaStaging."Reference No." := ReferenceNo;
        WaMediaStaging."File Extension" := FileExt;
        WaMediaStaging."Upload Retry Count" := 0;
        if not WaMediaStaging.Insert(true) then begin
            ErrorText := 'Failed to insert staged media record.';
            Logger.LogWithContext(ErrorText, 'Error', 'WhatsApp Mgmt.TryStageMedia', 0, 0, ReferenceNo);
            exit(false);
        end;

        StagedMediaRecId := WaMediaStaging.RecordId;
        exit(true);
    end;

    // [TryFunction]
    // local procedure TryStageMediaInternal(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text; var StagedMediaRecId: RecordId)
    // var
    //     WaMediaStaging: Record "Wa Media Staging";
    //     OutStream: OutStream;
    // begin
    //     if Placeholder = '' then
    //         Placeholder := GenerateRandomPlaceholder();

    //     if ReferenceNo = '' then
    //         Error('Reference No. is required when staging WhatsApp media.');

    //     if FileExt = '' then
    //         Error('File Extension is required when staging WhatsApp media.');

    //     if FileInstream.EOS() then
    //         Error('File stream is empty when staging WhatsApp media.');

    //     WaMediaStaging.Init();
    //     WaMediaStaging.Placeholder := Placeholder;
    //     WaMediaStaging.FileBlob.CreateOutStream(OutStream);
    //     CopyStream(OutStream, FileInstream);
    //     WaMediaStaging.Status := WaMediaStaging.Status::Pending;
    //     WaMediaStaging."Reference No." := ReferenceNo;
    //     WaMediaStaging."File Extension" := FileExt;
    //     WaMediaStaging."Upload Retry Count" := 0;
    //     WaMediaStaging.Insert(true);

    //     StagedMediaRecId := WaMediaStaging.RecordId;
    // end;

    /// <summary>
    /// Generates a unique secure placeholder text used to represent media attachment within a queued message.
    /// </summary>
    /// <returns>A unique random placeholder text.</returns>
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
                ErrorText := StrSubstNo('Invalid staged media record type for queue entry %1.', QueueEntryNo);
                exit(false);
            end;

            if not WaMediaStaging.Get(StagedMediaRecId) then begin
                ErrorText := StrSubstNo('Staged media record no longer exists for queue entry %1.', QueueEntryNo);
                exit(false);
            end;

            if WaMediaStaging.Status <> WaMediaStaging.Status::Pending then begin
                ErrorText := StrSubstNo('Staged media record %1 is not Pending.', WaMediaStaging."Entry No.");
                exit(false);
            end;

            if (WaMediaStaging."Queue Entry No." <> 0) and (WaMediaStaging."Queue Entry No." <> QueueEntryNo) then begin
                ErrorText := StrSubstNo('Staged media record %1 is already linked to queue entry %2.', WaMediaStaging."Entry No.", WaMediaStaging."Queue Entry No.");
                exit(false);
            end;
        end;

        foreach StagedMediaRecId in StagedMediaRecIds do begin
            WaMediaStaging.Get(StagedMediaRecId);
            WaMediaStaging."Queue Entry No." := QueueEntryNo;
            WaMediaStaging.Modify(true);
        end;

        exit(true);
    end;

    local procedure EnqueueStagedMediaTasks(StagedMediaRecIds: List of [RecordId])
    var
        StagedMediaRecId: RecordId;
        TaskIndex: Integer;
        BaseDelayMs: Integer;
        StaggerMs: Integer;
        TaskDelayMs: Integer;
    begin
        BaseDelayMs := 5000;
        StaggerMs := 15000;
        TaskIndex := 0;

        foreach StagedMediaRecId in StagedMediaRecIds do begin
            TaskDelayMs := BaseDelayMs + (TaskIndex * StaggerMs);
            TaskScheduler.CreateTask(Codeunit::"Upload Staged Media Task", Codeunit::"Upload Staged Media Task Err", true, CompanyName, CurrentDateTime() + TaskDelayMs, StagedMediaRecId);
            TaskIndex += 1;
        end;
    end;


    //Obsolete procedure, will be removed in future versions. Use TryStageMedia instead.
    [obsolete('This procedure is obsoleted, use TryStageMedia instead.', '1.0')]
    procedure TryUploadMediaStaging(Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text; var StagedMediaRecId: RecordId; var ErrorText: Text): Boolean
    begin

        exit(TryStageMedia(Placeholder, FileInstream, ReferenceNo, FileExt, StagedMediaRecId, ErrorText));
    end;

    //Obsolete procedure, will be removed in future versions. Use QueueTemplateMessage with media parameters instead.
    [obsolete('This procedure is obsoleted, use QueueTemplateMessage instead.', '1.0')]
    procedure InsertMessageQueue(PhoneNumber: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer; WithMedia: Boolean; StagedMediaRecId: RecordId)
    begin
        QueueTemplateMessage(PhoneNumber, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo, WithMedia, StagedMediaRecId);
    end;
    //Obsolete procedure, will be removed in future versions. Use QueueTemplateMessage.
    [obsolete('This procedure is obsoleted, use QueueTemplateMessage instead.', '1.0')]
    procedure InsertMessageQueue(PhoneNumber: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; ReferenceNo: Code[30]; ReferenceType: Text[50]; TableNo: Integer)
    begin
        QueueTemplateMessage(PhoneNumber, TemplateName, LanguageCode, Components, ReferenceNo, ReferenceType, TableNo)
    end;

    var
        WhatsAppService: Codeunit "WhatsApp Service";
        WhatsAppSetup: Record "WhatsApp Setup";
        Logger: Codeunit Logger;
        SetupValidator: Codeunit "WA Setup Validator";
}

namespace SarinAnalytics;

codeunit 51113 "WA Media Mgt"
{
    internal procedure ReplaceUploadedMediaInQueue(var MediaStaging: Record "Wa Media Staging"; MediaId: Text; var ReadyToSend: Boolean; var ErrorText: Text): Boolean
    var
        MessageQueue: Record "WhatsApp Message Queue";
        MediaStaging2: Record "Wa Media Staging";
        QueueState: Codeunit "WA Queue State Mgt";
        OutStr: OutStream;
        PayloadText: Text;
        OriginalPayloadText: Text;
    begin
        ReadyToSend := false;
        Clear(ErrorText);

        if MediaStaging."Queue Entry No." = 0 then begin
            ErrorText := StrSubstNo('Queue entry is not linked for media staging %1.', MediaStaging."Entry No.");
            exit(false);
        end;

        if not MessageQueue.Get(MediaStaging."Queue Entry No.") then begin
            ErrorText := StrSubstNo('WA message queue entry %1 was not found.', MediaStaging."Queue Entry No.");
            exit(false);
        end;

        if not QueueState.TryGetComponentsText(MessageQueue."Entry No.", PayloadText, ErrorText) then
            exit(false);

        if not ReplacePlaceholder(MediaStaging, MediaId, PayloadText, ErrorText) then
            exit(false);

        OriginalPayloadText := PayloadText;
        Clear(MessageQueue.Components);
        MessageQueue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(OriginalPayloadText);
        MessageQueue.Modify(true);

        MediaStaging2.Reset();
        MediaStaging2.SetRange("Queue Entry No.", MessageQueue."Entry No.");
        MediaStaging2.SetRange(Status, MediaStaging2.Status::Failed);
        if not MediaStaging2.IsEmpty() then begin
            ErrorText := StrSubstNo('One or more media uploads failed for queue entry %1.', MessageQueue."Entry No.");
            exit(false);
        end;

        MediaStaging2.Reset();
        MediaStaging2.SetRange("Queue Entry No.", MessageQueue."Entry No.");
        MediaStaging2.SetRange(Status, MediaStaging2.Status::Pending);
        if MediaStaging2.IsEmpty() then begin
            MessageQueue."Message Status" := MessageQueue."Message Status"::Pending;
            MessageQueue."Error Message" := '';
            MessageQueue."Last Error At" := 0DT;
            MessageQueue."Next Attempt At" := CurrentDateTime();
            MessageQueue."Scheduled At" := 0DT;
            MessageQueue."Scheduled By" := '';
            MessageQueue.Modify(true);
            ReadyToSend := true;
        end;

        exit(true);
    end;

    local procedure ReplacePlaceholder(var MediaStaging: Record "Wa Media Staging"; MediaId: Text; var PayloadText: Text; var ErrorText: Text): Boolean
    var
        OriginalPayloadText: Text;
    begin
        if MediaStaging.Placeholder = '' then begin
            ErrorText := 'Placeholder is not set.';
            exit(false);
        end;

        if StrPos(PayloadText, MediaStaging.Placeholder) = 0 then begin
            ErrorText := 'Placeholder is not found in the payload.';
            exit(false);
        end;

        OriginalPayloadText := PayloadText;
        PayloadText := OriginalPayloadText.Replace(MediaStaging.Placeholder, MediaId);

        if PayloadText = OriginalPayloadText then begin
            ErrorText := 'Payload was not changed during placeholder replacement.';
            exit(false);
        end;

        if StrPos(PayloadText, MediaStaging.Placeholder) > 0 then begin
            ErrorText := 'Placeholder is still present in the payload after replacement.';
            exit(false);
        end;

        if StrPos(PayloadText, MediaId) = 0 then begin
            ErrorText := 'Media ID is not found in the payload.';
            exit(false);
        end;

        exit(true);
    end;
}

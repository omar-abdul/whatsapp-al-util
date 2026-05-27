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
    begin
        ReadyToSend := false;
        Clear(ErrorText);

        if MediaStaging."Queue Entry No." = 0 then begin
            ErrorText := StrSubstNo('Queue entry is not linked for media staging %1.', MediaStaging."Entry No.");
            exit(false);
        end;

        MessageQueue.LockTable();
        if not MessageQueue.Get(MediaStaging."Queue Entry No.") then begin
            ErrorText := StrSubstNo('WA message queue entry %1 was not found.', MediaStaging."Queue Entry No.");
            exit(false);
        end;

        if not QueueState.TryGetComponentsText(MessageQueue."Entry No.", PayloadText, ErrorText) then
            exit(false);

        if not ReplacePlaceholder(MediaStaging, MediaId, PayloadText, ErrorText) then
            exit(false);

        Clear(MessageQueue.Components);
        MessageQueue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(PayloadText);
        MessageQueue.Modify(true);
        Commit();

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
            MessageQueue.LockTable();
            if MessageQueue.Get(MediaStaging."Queue Entry No.") then begin
                MessageQueue."Message Status" := MessageQueue."Message Status"::Pending;
                MessageQueue."Error Message" := '';
                MessageQueue."Last Error At" := 0DT;
                MessageQueue."Next Attempt At" := CurrentDateTime();
                MessageQueue."Scheduled At" := 0DT;
                MessageQueue."Scheduled By" := '';
                MessageQueue.Modify(true);
                Commit();
                ReadyToSend := true;
            end;
        end;

        exit(true);
    end;

    local procedure ReplacePlaceholder(var MediaStaging: Record "Wa Media Staging"; MediaId: Text; var PayloadText: Text; var ErrorText: Text): Boolean
    begin
        if MediaStaging.Placeholder = '' then begin
            ErrorText := 'Placeholder is not set.';
            exit(false);
        end;

        if StrPos(PayloadText, MediaStaging.Placeholder) = 0 then begin
            ErrorText := 'Placeholder is not found in the payload.';
            exit(false);
        end;

        PayloadText := PayloadText.Replace(MediaStaging.Placeholder, MediaId);

        if StrPos(PayloadText, MediaId) = 0 then begin
            ErrorText := 'Media ID is not found in the payload after replacement.';
            exit(false);
        end;

        exit(true);
    end;
}

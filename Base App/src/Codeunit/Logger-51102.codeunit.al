namespace SarinAnalytics;

codeunit 51102 "Logger"

{

    procedure Log(Message: Text)
    begin
        LogWithContext(Message, 'Info', '', 0, 0, '');
    end;

    procedure LogWithContext(Message: Text; Severity: Text[20]; Source: Text[100]; QueueEntryNo: Integer; StagingEntryNo: Integer; ReferenceNo: Code[30])
    var
        WhatsAppLog: Record "WhatsApp Log";
    begin
        WhatsAppLog.Init();
        WhatsAppLog."Log Message" := CopyStr(Message, 1, MaxStrLen(WhatsAppLog."Log Message"));
        WhatsAppLog."Log Date" := CurrentDateTime();
        WhatsAppLog.Severity := CopyStr(Severity, 1, MaxStrLen(WhatsAppLog.Severity));
        WhatsAppLog.Source := CopyStr(Source, 1, MaxStrLen(WhatsAppLog.Source));
        WhatsAppLog."Queue Entry No." := QueueEntryNo;
        WhatsAppLog."Staging Entry No." := StagingEntryNo;
        WhatsAppLog."Reference No." := ReferenceNo;
        WhatsAppLog.Insert();
    end;
}
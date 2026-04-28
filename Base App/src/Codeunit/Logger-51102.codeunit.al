namespace SarinAnalytics;

codeunit 51102 "Logger"


{
    Access = Internal;
    internal procedure Log(Message: Text)
    var
        WhatsappLog: Record "Whatsapp Log";
    begin
        WhatsappLog.Init();
        WhatsappLog."Log Message" := Message;
        WhatsappLog."Log Date" := CurrentDateTime();
        WhatsappLog.Insert();
    end;
}
namespace SarinAnalytics;

codeunit 51110 "WA Setup Validator"
{
    internal procedure EnsureCanSendMessage()
    var
        WhatsAppSetup: Record "WhatsApp Setup";
        PhoneNumberID: Text[100];
    begin
        GetSetup(WhatsAppSetup);
        EnsureCommonSetup(WhatsAppSetup);
        WhatsAppSetup.GetPhoneNumberID(PhoneNumberID);
        if PhoneNumberID = '' then
            Error('WhatsApp Phone Number ID must be configured before sending messages.');
    end;

    internal procedure EnsureCanSyncTemplates()
    var
        WhatsAppSetup: Record "WhatsApp Setup";
        WhatsAppBusinessID: Text[100];
    begin
        GetSetup(WhatsAppSetup);
        EnsureCommonSetup(WhatsAppSetup);
        WhatsAppSetup.GetWhatsAppBusinessID(WhatsAppBusinessID);
        if WhatsAppBusinessID = '' then
            Error('WhatsApp Business ID must be configured before syncing templates.');
    end;

    internal procedure EnsureCanUploadMedia()
    begin
        EnsureCanSendMessage();
    end;

    internal procedure EnsureCanDownloadMedia()
    begin
        EnsureCanSendMessage();
    end;

    local procedure GetSetup(var WhatsAppSetup: Record "WhatsApp Setup")
    begin
        if not WhatsAppSetup.Get() then
            Error('WhatsApp Setup must be created before using WhatsApp services.');
    end;

    local procedure EnsureCommonSetup(var WhatsAppSetup: Record "WhatsApp Setup")
    begin
        if WhatsAppSetup."API URL" = '' then
            Error('WhatsApp API URL must be configured.');

        if WhatsAppSetup."API Version" = '' then
            Error('WhatsApp API Version must be configured.');

        if WhatsAppSetup."Retry Attempts" < 0 then
            Error('WhatsApp Retry Attempts cannot be negative.');

        if not WhatsAppSetup.ApiKeyExists() then
            Error('WhatsApp API Key must be configured.');
    end;
}

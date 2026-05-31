namespace SarinAnalytics;

using System.Threading;
using SarinAnalytics;

page 51100 "WhatsApp Setup"
{
    PageType = Card;
    SourceTable = "WhatsApp Setup";
    AccessByPermission = tabledata "WhatsApp Setup" = R;
    ApplicationArea = All;
    UsageCategory = Administration;
    Caption = 'WhatsApp Setup';
    InsertAllowed = false;
    DeleteAllowed = false;
    DataCaptionExpression = '';

    layout
    {
        area(Content)
        {
            group(Setup)
            {
                Caption = 'Setup';
                AboutText = 'Set up the WhatsApp API, Phone Number ID, and WhatsApp Business ID';

                field("Phone Number ID"; PhoneNumberID)
                {
                    Caption = 'Phone Number ID';
                    Editable = PageEdit;
                    trigger OnValidate()
                    begin
                        Rec.SetPhoneNumberID(PhoneNumberID);
                    end;
                }
                field("WhatsApp Business ID"; WhatsAppBusinessID)
                {
                    Caption = 'WhatsApp Business ID';
                    Editable = PageEdit;
                    trigger OnValidate()
                    begin
                        Rec.SetWhatsAppBusinessID(WhatsAppBusinessID);
                    end;
                }
                field("API URL"; Rec."API URL")
                {
                    Caption = 'API URL';
                }
                field("Dispatch Method"; Rec."Dispatch Method")
                {
                    Caption = 'Dispatch Method';
                    ToolTip = 'Specifies the method to dispatch the message. Task Scheduler sends the message immediately, while Job Queue sends the message asynchronously.';
                    AboutText = 'Specifies the method to dispatch the message. Task Scheduler sends the message immediately, while Job Queue sends the message asynchronously.';
                    trigger OnValidate()
                    begin
                        HandleJobQueueSetup();
                    end;

                }
                field("API Key"; ApiKey)
                {
                    Caption = 'Set/Replace API Key';
                    ToolTip = 'Enter a new WhatsApp API key. The existing stored key is not displayed. Use Clear API Key to remove it.';
                    ExtendedDatatype = Masked;
                    Editable = PageEdit;

                    trigger OnValidate()
                    var
                    begin
                        SaveApiKey(ApiKey);
                    end;

                }
                field("API Key Exists"; ApiKeyExists)
                {
                    Caption = 'API Key Exists';
                    Editable = false;
                    AboutText = 'Automatically set based on the API key stored in the isolated storage.';
                    ToolTip = 'Automatically set based on the API key stored in the isolated storage.';

                }
                field("API Version"; Rec."API Version")
                {
                    Caption = 'API Version';
                }
                field("Retry Attempts"; Rec."Retry Attempts")
                {
                    Caption = 'Max Retries';
                    ToolTip = 'Maximum number of retry attempts after a send or media upload failure.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearApiKey)
            {
                ApplicationArea = All;
                Caption = 'Clear API Key';
                ToolTip = 'Removes the stored WhatsApp API key from isolated storage.';
                Image = ClearLog;

                trigger OnAction()
                begin
                    Rec.ClearApiKey();
                    ApiKey := '';
                    ApiKeyExists := false;
                    Message('WhatsApp API key has been cleared.');
                end;
            }


        }
        area(Promoted)
        {
            actionref(ClearApiKeyActionRef; ClearApiKey)
            {
            }
        }


    }



    trigger OnOpenPage()
    begin
        if Rec.isEmpty() then
            Rec.Insert(true);

        Rec.GetPhoneNumberID(PhoneNumberID);
        Rec.GetWhatsAppBusinessID(WhatsAppBusinessID);
        ApiKeyExists := Rec.ApiKeyExists();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        PageEdit := CurrPage.Editable;
    end;

    var
        PageEdit: Boolean;
        ApiKey: Text;
        PhoneNumberID: Text[100];
        WhatsAppBusinessID: Text[100];
        ApiKeyExists: Boolean;

    local procedure HandleJobQueueSetup()
    var
        InstallationEvent: Codeunit "Installation Event";
    begin
        // Single source of truth for WA Dispatcher JQE setup.
        // All creation/status logic lives in Installation Event.
        InstallationEvent.HandleJobQueueSetup();
    end;

    [NonDebuggable]
    local procedure SaveApiKey(ApiKey: Text)
    var
        ApiKeySecretText: SecretText;
    begin
        ApiKeySecretText := ApiKey;
        Rec.SetApiKey(ApiKeySecretText);
        ApiKeyExists := Rec.ApiKeyExists();
    end;




}
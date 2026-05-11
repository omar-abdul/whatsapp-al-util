namespace SarinAnalytics;

using System.Threading;
using SarinAnalytics;

page 51100 "Whatsapp Setup"
{
    PageType = Card;
    SourceTable = "Whatsapp Setup";
    ApplicationArea = All;
    UsageCategory = Administration;
    Caption = 'Whatsapp Setup';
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
                AboutText = 'Setup the Whatsapp API and the Phone Number ID and Whatsapp Business ID';

                field("Phone Number ID"; PhoneNumberID)
                {
                    Caption = 'Phone Number ID';
                    Editable = PageEdit;
                    trigger OnValidate()
                    begin
                        Rec.SetPhoneNumberID(PhoneNumberID);
                    end;
                }
                field("Whatsapp Business ID"; WhatsappBusinessID)
                {
                    Caption = 'Whatsapp Business ID';
                    Editable = PageEdit;
                    trigger OnValidate()
                    begin
                        Rec.SetWhatsappBusinessID(WhatsappBusinessID);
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
                    Caption = 'API Key';
                    ToolTip = 'Specifies the API key for the Whatsapp API.';
                    ExtendedDatatype = Masked;
                    Editable = PageEdit;

                    trigger OnValidate()
                    var
                    begin
                        SaveApiKey(ApiKey);
                    end;

                }
                field("API Version"; Rec."API Version")
                {
                    Caption = 'API Version';
                }
                field("Retry Attempts"; Rec."Retry Attempts")
                {
                    Caption = 'Retry Attempts';
                }
                field("API Key Exists"; ApiKeyExists)
                {
                    Caption = 'API Key Exists';
                    Editable = false;
                    AboutText = 'Automatically set based on the API key stored in the isolated storage.';
                    ToolTip = 'Automatically set based on the API key stored in the isolated storage.';

                }
            }
        }
    }



    trigger OnOpenPage()
    begin
        if Rec.isEmpty() then
            Rec.Insert(true);

        Rec.GetPhoneNumberID(PhoneNumberID);
        Rec.GetWhatsappBusinessID(WhatsappBusinessID);
        Rec.GetApiKey(ApiSecretText);
        ApiKeyExists := not ApiSecretText.IsEmpty();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        PageEdit := CurrPage.Editable;
    end;

    var
        PageEdit: Boolean;
        ApiKey: Text;
        PhoneNumberID: Text[100];
        WhatsappBusinessID: Text[100];
        ApiSecretText: SecretText;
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
    end;




}
namespace SarinAnalytics;

using System.Threading;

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
        JobQueueEntry: Record "Job Queue Entry";

    begin


        JobQueueEntry.SetRange("Object Type to Run", JobQueueEntry."Object Type to Run"::Codeunit);
        JobQueueEntry.SetRange("Object ID to Run", Codeunit::"WA Dispatcher");

        if JobQueueEntry.FindFirst() then begin
            if Rec."Dispatch Method" = rec."Dispatch Method"::"Job Queue" then
                JobQueueEntry.SetStatus(JobQueueEntry.Status::"Ready")
            else
                JobQueueEntry.SetStatus(JobQueueEntry.Status::"On Hold");
        end else begin
            JobQueueEntry.Init();
            JobQueueEntry.ID := CreateGuid();
            JobQueueEntry."Object Type to Run" := JobQueueEntry."Object Type to Run"::Codeunit;
            JobQueueEntry."Object ID to Run" := Codeunit::"WA Dispatcher";

            // Set recurrence BEFORE calling Insert(true)
            JobQueueEntry."Run on Mondays" := true;
            JobQueueEntry."Run on Tuesdays" := true;
            JobQueueEntry."Run on Wednesdays" := true;
            JobQueueEntry."Run on Thursdays" := true;
            JobQueueEntry."Run on Fridays" := true;
            JobQueueEntry."Run on Saturdays" := true;
            JobQueueEntry."Run on Sundays" := true;
            JobQueueEntry."No. of Minutes between Runs" := 2;
            JobQueueEntry.Insert(true);
            // FIX: Set a Starting Time so BC can calculate the next interval reliably
            JobQueueEntry.Validate("Recurring Job", true);
            JobQueueEntry.Validate("Starting Time", 000000T);
            JobQueueEntry.Validate("Maximum No. of Attempts to Run", 3);
            JobQueueEntry.Validate("Earliest Start Date/Time", CurrentDateTime);


            JobQueueEntry.Modify(true);

            // Start the Job Queue automatically
            Codeunit.Run(Codeunit::"Job Queue - Enqueue", JobQueueEntry);
        end;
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
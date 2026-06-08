namespace SarinAnalytics;

table 51100 "WhatsApp Setup"
{
    DataClassification = CustomerContent;
    Caption = 'WhatsApp Setup';

    fields
    {
        field(1; "Code"; Code[20])
        {
            Caption = 'Code';

            InitValue = 'DEFAULT';

            trigger OnValidate()
            begin
                if xRec."Code" <> '' then
                    Error('Setup record cannot be modified');
            end;


        }

        field(3; "API URL"; Text[250])
        {
            Caption = 'API URL';


        }
        field(4; "Dispatch Method"; Option)
        {
            Caption = 'Dispatch Method';

            OptionMembers = "Task Scheduler","Job Queue";
            OptionCaption = 'Task Scheduler,Job Queue';

        }
        field(5; "API Version"; Enum "Wa Version")
        {
            Caption = 'API Version';
            InitValue = "v25.0";
        }
        field(6; "Retry Attempts"; Integer)
        {
            Caption = 'Max Retries';
            ToolTip = 'Maximum number of retry attempts after a send or media upload failure.';
            InitValue = 3;
        }
    }

    keys
    {
        key(PK; "Code")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    begin
        if "Code" = '' then begin
            "Code" := 'DEFAULT';
        end;
    end;


    //Isolated Storage Getters and Setters
    internal procedure SetApiKey(ApiKey: SecretText)
    begin
        IsolatedStorage.SetEncrypted(ApiKey_Lbl, ApiKey, DataScope_Module::Module);
       
        
    end;

    internal procedure ClearApiKey()
    begin
        if IsolatedStorage.Contains(ApiKey_Lbl, DataScope_Module::Module) then
            IsolatedStorage.Delete(ApiKey_Lbl, DataScope_Module::Module);
    end;

    internal procedure GetApiKey(var ApiKey: SecretText)
    begin
        if IsolatedStorage.Contains(ApiKey_Lbl, DataScope_Module::Module) then begin
            IsolatedStorage.Get(ApiKey_Lbl, DataScope_Module::Module, ApiKey);
        end else
            ApiKey := SecretText.SecretStrSubstNo('');
    end;

    internal procedure ApiKeyExists(): Boolean
    var
        ApiKey: SecretText;
    begin
        GetApiKey(ApiKey);
        exit(not ApiKey.IsEmpty());
    end;

    internal procedure SetPhoneNumberID(PhoneNumberID: Text[100])
    begin
        IsolatedStorage.Set(PhoneNumberID_Lbl, PhoneNumberID, DataScope_Module::Module);
    end;

    internal procedure GetPhoneNumberID(var PhoneNumberID: Text[100])
    begin
        if IsolatedStorage.Contains(PhoneNumberID_Lbl, DataScope_Module::Module) then begin
            IsolatedStorage.Get(PhoneNumberID_Lbl, DataScope_Module::Module, PhoneNumberID);
        end else
            PhoneNumberID := '';
    end;


    internal procedure SetWhatsAppBusinessID(WhatsAppBusinessID: Text[100])
    begin
        IsolatedStorage.Set(WhatsAppBusinessID_Lbl, WhatsAppBusinessID, DataScope_Module::Module);
    end;

    internal procedure GetWhatsAppBusinessID(var WhatsAppBusinessID: Text[100])
    begin
        if IsolatedStorage.Contains(WhatsAppBusinessID_Lbl, DataScope_Module::Module) then begin
            IsolatedStorage.Get(WhatsAppBusinessID_Lbl, DataScope_Module::Module, WhatsAppBusinessID);
        end else
            WhatsAppBusinessID := '';
    end;

    internal procedure GetDefault(var WhatsAppSetup: Record "WhatsApp Setup"): Boolean
    begin
        exit(WhatsAppSetup.Get(DefaultSetupCodeTxt));
    end;

    internal procedure GetDefaultOrError(var WhatsAppSetup: Record "WhatsApp Setup")
    begin
        if not GetDefault(WhatsAppSetup) then
            Error('WhatsApp Setup must be created before using WhatsApp services.');
    end;

    var
        DefaultSetupCodeTxt: Label 'DEFAULT', Locked = true;
        ApiKey_Lbl: Label 'ApiKey', Locked = true;
        PhoneNumberID_Lbl: Label 'PhoneNumberID', Locked = true;
        WhatsAppBusinessID_Lbl: Label 'WhatsAppBusinessID', Locked = true;
        DataScope_Module: DataScope;

}
namespace SarinAnalytics;

table 51100 "Whatsapp Setup"
{
    DataClassification = CustomerContent;
    Caption = 'Whatsapp Setup';

    fields
    {
        field(1; "Code"; Code[20])
        {
            Caption = 'Code';
            DataClassification = SystemMetadata;
            InitValue = 'DEFAULT';

            trigger OnValidate()
            begin
                if xRec."Code" <> '' then
                    Error('Setup record cannot be modified');
            end;


        }
        field(2; "Phone Number ID"; Code[20])
        {
            Caption = 'Phone Number ID';
            DataClassification = EndUserPseudonymousIdentifiers;

        }
        field(3; "API URL"; Text[250])
        {
            Caption = 'API URL';
            DataClassification = CustomerContent;

        }
        field(4; "Dispatch Method"; Option)
        {
            Caption = 'Dispatch Method';
            DataClassification = CustomerContent;
            OptionMembers = "Task Scheduler","Job Queue";
            OptionCaption = 'Task Scheduler,Job Queue';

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
}
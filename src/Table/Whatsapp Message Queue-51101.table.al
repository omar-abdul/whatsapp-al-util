namespace SarinAnalytics;

table 51101 "Whatsapp Message Queue"
{
    DataClassification = CustomerContent;
    Caption = 'Whatsapp Message Queue';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            DataClassification = SystemMetadata;
            AutoIncrement = true;
        }

        field(2; "Template Name"; Text[250])
        {
            Caption = 'Template Name';

        }
        field(3; "Reciepient Phone Number"; Text[250])
        {
            Caption = 'Reciepient Phone Number';
            DataClassification = EndUserIdentifiableInformation;
        }
        field(4; "Language Code"; Code[10])
        {
            Caption = 'Language Code';
            DataClassification = SystemMetadata;
        }
        field(5; "Components"; Blob)
        {
            Caption = 'Components';

        }
        field(6; "Date Created"; Date)
        {
            Caption = 'Date Created';
            DataClassification = SystemMetadata;
            Editable = false;

        }
        field(7; "Message Status"; Enum "Message Status Type")
        {
            Caption = 'Message Status';
            DataClassification = SystemMetadata;
        }
        field(8; "Error Message"; Text[2048])
        {
            Caption = 'Error Message';
            DataClassification = SystemMetadata;
        }
        field(10; "Retry Count"; Integer)
        {
            Caption = 'Retry Count';
            DataClassification = SystemMetadata;
            InitValue = 0;
            Editable = false;
        }
        field(11; "Whatsapp Message ID"; Text[100])
        {
            Caption = 'Whatsapp Message ID';
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(12; "Reference No."; Code[30])
        {
            Caption = 'Reference No.';
            DataClassification = SystemMetadata;
        }
        field(13; "Reference Type"; Text[50])
        {
            Caption = 'Reference Type';
            DataClassification = SystemMetadata;
        }
        field(14; "Table No."; Integer)
        {
            Caption = 'Table No.';
            DataClassification = SystemMetadata;
        }

    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}
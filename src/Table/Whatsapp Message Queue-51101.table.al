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
        }
        field(2; "Source Type"; Enum "Whatsapp Source Type")
        {
            Caption = 'Source Type';
            DataClassification = SystemMetadata;
        }
        field(3; "Source No."; Code[20])
        {
            Caption = 'Source No.';
            DataClassification = EndUserIdentifiableInformation;
        }
        field(4; "Whatsapp Message"; Text[2048])
        {
            Caption = 'Whatsapp Message';
            DataClassification = EndUserIdentifiableInformation;
        }
        field(5; "Reciepient Phone Number"; Text[250])
        {
            Caption = 'Reciepient Phone Number';
            DataClassification = EndUserIdentifiableInformation;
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
        field(8; "Error Message"; Text[250])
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


    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}
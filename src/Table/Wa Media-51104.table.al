namespace SarinAnalytics;

table 51104 "Wa Media"
{
    DataClassification = CustomerContent;
    Caption = 'Wa Media';

    fields
    {
        field(1; "Media Id"; Text[100])
        {
            Caption = 'Media Id';
            DataClassification = SystemMetadata;
        }
        field(2; "Media Type"; Text[100])
        {
            Caption = 'Media Type';
            DataClassification = SystemMetadata;
        }


        field(3; "Date Uploaded"; Date)
        {
            Caption = 'Date Uploaded';
            DataClassification = SystemMetadata;
        }
        field(4; "Reference No."; Code[30])
        {
            Caption = 'Reference No.';
            DataClassification = SystemMetadata;
        }
        field(5; "Reference Type"; Text[100])
        {
            Caption = 'Reference Type';
            DataClassification = SystemMetadata;
        }
        field(7; "Table No."; Integer)
        {
            Caption = 'Table No.';
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Media Id")
        {
            Clustered = true;
        }
    }


}
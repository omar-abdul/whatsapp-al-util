namespace SarinAnalytics;

table 51104 "Wa Media"
{
    DataClassification = CustomerContent;
    Caption = 'Wa Media';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            DataClassification = SystemMetadata;
            AutoIncrement = true;
        }
        field(2; "Media Id"; Text[100])
        {
            Caption = 'Media Id';
            DataClassification = SystemMetadata;
        }
        field(3; "Media Type"; Text[100])
        {
            Caption = 'Media Type';
            DataClassification = SystemMetadata;
        }
        field(4; "Date Uploaded"; DateTime)
        {
            Caption = 'Date Uploaded';
            DataClassification = SystemMetadata;
        }
        field(5; "Reference No."; Code[30])
        {
            Caption = 'Reference No.';
            DataClassification = SystemMetadata;
        }


    }

    keys
    {
        key(PK; "Entry No.", "Media Id")
        {
            Clustered = true;
        }
    }


}
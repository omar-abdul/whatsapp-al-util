namespace SarinAnalytics;

table 51102 "Whatsapp Log"
{
    DataClassification = CustomerContent;
    Caption = 'Whatsapp Log';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            DataClassification = SystemMetadata;
            AutoIncrement = true;
        }
        field(2; "Log Message"; Text[500])
        {
            Caption = 'Log Message';
            DataClassification = SystemMetadata;
        }
        field(3; "Log Date"; DateTime)
        {
            Caption = 'Log Date';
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
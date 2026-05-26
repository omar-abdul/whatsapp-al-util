namespace SarinAnalytics;

table 51102 "WhatsApp Log"
{
    DataClassification = CustomerContent;
    Caption = 'WhatsApp Log';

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
        field(4; Severity; Text[20])
        {
            Caption = 'Severity';
            DataClassification = SystemMetadata;
        }
        field(5; Source; Text[100])
        {
            Caption = 'Source';
            DataClassification = SystemMetadata;
        }
        field(6; "Queue Entry No."; Integer)
        {
            Caption = 'Queue Entry No.';
            DataClassification = SystemMetadata;
        }
        field(7; "Staging Entry No."; Integer)
        {
            Caption = 'Staging Entry No.';
            DataClassification = SystemMetadata;
        }
        field(8; "Reference No."; Code[30])
        {
            Caption = 'Reference No.';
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
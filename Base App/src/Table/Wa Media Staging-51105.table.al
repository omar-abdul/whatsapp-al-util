namespace SarinAnalytics;

table 51105 "Wa Media Staging"
{
    DataClassification = CustomerContent;
    Caption = 'Wa Media Staging';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            DataClassification = CustomerContent;
            AutoIncrement = true;
        }
        field(2; Placeholder; Text[250])
        {
            Caption = 'Placeholder Text';
            DataClassification = CustomerContent;
        }
        field(3; FileBlob; Blob)
        {
            Caption = 'File Blob';
            DataClassification = CustomerContent;
        }
        field(4; "Reference No."; Code[30])
        {
            Caption = 'Reference No.';
            DataClassification = CustomerContent;
        }
        field(5; Status; Option)
        {
            Caption = 'Status';
            DataClassification = CustomerContent;
            OptionMembers = Pending,Completed,Failed;
            OptionCaption = 'Pending,Completed,Failed';
        }
        field(6; "File Extension"; Text[10])
        {
            Caption = 'Extension';
            DataClassification = CustomerContent;
        }
        field(7; "Queue Entry No."; Integer)
        {
            Caption = 'Queue Entry No.';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(8; "Uploaded Media ID"; Text[250])
        {
            Caption = 'Uploaded Media ID';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(9; "Upload Retry Count"; Integer)
        {
            Caption = 'Upload Retry Count';
            DataClassification = CustomerContent;
            Editable = false;
            InitValue = 0;
        }


    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(QueueEntry; "Queue Entry No.")
        {
        }
    }
}
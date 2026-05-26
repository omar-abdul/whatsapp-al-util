namespace SarinAnalytics;

table 51103 "WhatsApp Templates"
{
    DataClassification = CustomerContent;
    Caption = 'WhatsApp Templates';

    fields
    {
        field(1; "Template ID"; Text[250])
        {
            Caption = 'Template ID';

        }
        field(2; "Template Name"; Text[250])
        {
            Caption = 'Template Name';

        }
        field(3; "Language Code"; Code[10])
        {
            Caption = 'Language Code';

        }
        field(4; "Category"; Text[250])
        {
            Caption = 'Category';

        }
        field(5; "Status"; Text[250])
        {
            Caption = 'Status';
            DataClassification = SystemMetadata;
        }
        field(6; "Parameter Format"; Text[250])
        {
            Caption = 'Parameter Format';
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Template ID")
        {
            Clustered = true;
        }
    }
}
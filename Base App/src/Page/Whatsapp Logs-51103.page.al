namespace SarinAnalytics;

page 51103 "WhatsApp Logs"
{
    PageType = List;
    SourceTable = "WhatsApp Log";
    AccessByPermission = tabledata "WhatsApp Log" = R;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTableView = sorting("Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(list)
            {
                Caption = 'General';
                field("Entry No."; Rec."Entry No.") { }
                field("Log Message"; Rec."Log Message") { }
                field("Log Date"; Rec."Log Date") { }
                field(Severity; Rec.Severity) { }
                field(Source; Rec.Source) { }
                field("Queue Entry No."; Rec."Queue Entry No.") { }
                field("Staging Entry No."; Rec."Staging Entry No.") { }
                field("Reference No."; Rec."Reference No.") { }

            }
        }
    }


}
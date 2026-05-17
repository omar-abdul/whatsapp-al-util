namespace SarinAnalytics;

page 51103 "Whatsapp Logs"
{
    PageType = List;
    SourceTable = "Whatsapp Log";
    AccessByPermission = tabledata "Whatsapp Log" = R;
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

            }
        }
    }


}
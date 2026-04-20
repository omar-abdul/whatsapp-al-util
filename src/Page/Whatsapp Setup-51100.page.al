namespace SarinAnalytics;

page 51100 "Whatsapp Setup"
{
    PageType = Card;
    SourceTable = "Whatsapp Setup";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ActionName)
            {
                ApplicationArea = All;
                Caption = 'Action Name';

                trigger OnAction()
                begin
                    // Action logic here
                end;
            }
        }
    }
}
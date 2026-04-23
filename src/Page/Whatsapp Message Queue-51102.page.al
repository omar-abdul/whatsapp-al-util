namespace SarinAnalytics;

page 51102 "Whatsapp Message Queue"
{
    PageType = Card;
    SourceTable = "Whatsapp Message Queue";
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Template Name"; Rec."Template Name") { }
                field("Reciepient Phone Number"; Rec."Reciepient Phone Number") { }
                field("Language Code"; Rec."Language Code") { }
                field("Components"; Rec."Components") { }
                field("Date Created"; Rec."Date Created") { }
                field("Message Status"; Rec."Message Status") { }
                field("Error Message"; Rec."Error Message") { }
                field("Retry Count"; Rec."Retry Count") { }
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
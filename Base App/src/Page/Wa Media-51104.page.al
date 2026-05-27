namespace SarinAnalytics;

page 51104 "Wa Media"
{
    PageType = List;
    Caption = 'Wa Media List';
    SourceTable = "Wa Media";
    AccessByPermission = tabledata "Wa Media" = R;
    ApplicationArea = All;
    UsageCategory = Administration;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting("Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(list)
            {
                Caption = 'General';
                field("Entry No."; Rec."Entry No.") { }
                field("Media Id"; Rec."Media Id") { }
                field("Reference No."; Rec."Reference No.") { }
                field("Media Type"; Rec."Media Type") { }
                field("Date Uploaded"; Rec."Date Uploaded") { }
                field("Days Remaining"; DaysRemaining) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DownloadMedia)
            {
                ApplicationArea = All;
                Caption = 'Download';
                ToolTip = 'Downloads the selected media file from WhatsApp.';
                Image = ExportFile;

                trigger OnAction()
                var
                    WhatsAppMgmt: Codeunit "WhatsApp Mgmt";
                begin
                    WhatsAppMgmt.DownloadMedia(Rec."Media Id", Rec."Media Type");
                end;
            }
        }
    }


    var
        DaysRemaining: Integer;

    trigger OnAfterGetRecord()
    begin
        DaysRemaining := 30 - (Today() - Rec."Date Uploaded".Date());
        if DaysRemaining < 0 then
            DaysRemaining := 0;
    end;
}
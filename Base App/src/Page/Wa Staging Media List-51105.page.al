namespace SarinAnalytics;

page 51105 "Wa Staging Media List"
{
    PageType = List;
    SourceTable = "Wa Media Staging";
    AccessByPermission = tabledata "Wa Media Staging" = R;
    ApplicationArea = All;
    UsageCategory = Administration;
    Caption = 'Wa Staging Media List';
    Editable = false;
    SourceTableView = sorting("Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the media staging entry number.';
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the staging upload status.';
                    StyleExpr = StatusStyleExpr;
                }
                field("Queue Entry No."; Rec."Queue Entry No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the WhatsApp message queue entry linked to this staged media.';
                }
                field("Reference No."; Rec."Reference No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the reference number related to this staged media.';
                }
                field("File Extension"; Rec."File Extension")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the staged file extension.';
                }
                field(Placeholder; Rec.Placeholder)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the placeholder that will be replaced with the uploaded WhatsApp media ID.';
                }
                field("Uploaded Media ID"; Rec."Uploaded Media ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the uploaded WhatsApp media ID.';
                }
                field(HasFileBlob; HasFileBlob)
                {
                    ApplicationArea = All;
                    Caption = 'Has File';
                    ToolTip = 'Specifies whether this staging entry contains a file blob.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UploadNow)
            {
                ApplicationArea = All;
                Caption = 'Upload Now';
                Image = Attach;
                ToolTip = 'Uploads the selected pending staged media now and updates the linked WhatsApp queue payload.';

                trigger OnAction()
                var
                    MediaStaging: Record "Wa Media Staging";
                begin
                    CurrPage.SetSelectionFilter(MediaStaging);
                    if MediaStaging.FindSet() then
                        repeat
                            if MediaStaging.Status = MediaStaging.Status::Pending then
                                Codeunit.Run(Codeunit::"Upload Staged Media Task", MediaStaging);
                        until MediaStaging.Next() = 0;

                    CurrPage.Update(false);
                end;
            }
        }

        area(Promoted)
        {
            actionref(UploadNow_Promoted; UploadNow)
            {
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        SetCalculatedFields();
        SetStatusStyle();
    end;

    local procedure SetCalculatedFields()
    begin
        Rec.CalcFields(FileBlob);
        HasFileBlob := Rec.FileBlob.HasValue();
    end;

    local procedure SetStatusStyle()
    begin
        case Rec.Status of
            Rec.Status::Pending:
                StatusStyleExpr := 'Ambiguous';
            Rec.Status::Completed:
                StatusStyleExpr := 'Favorable';
            Rec.Status::Failed:
                StatusStyleExpr := 'Unfavorable';
            else
                StatusStyleExpr := 'Standard';
        end;
    end;

    var
        HasFileBlob: Boolean;
        StatusStyleExpr: Text;
}

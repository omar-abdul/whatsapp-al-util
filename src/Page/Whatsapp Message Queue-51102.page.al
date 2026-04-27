namespace SarinAnalytics;

page 51102 "Whatsapp Message Queue"
{
    PageType = List;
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
            action(ScheduleSend)
            {
                ApplicationArea = All;
                Caption = 'Schedule Send';
                ToolTip = 'Schedules pending messages for sending when Dispatch Method is Task Scheduler.';

                trigger OnAction()
                var
                    Dispatcher: Codeunit "WA Dispatcher";
                    ScheduledCount: Integer;
                begin
                    ScheduledCount := Dispatcher.SchedulePendingBulk();
                    if ScheduledCount = 0 then
                        Message('No pending messages were scheduled. Ensure Dispatch Method is Task Scheduler and queue has pending records.')
                    else
                        Message('%1 message(s) scheduled for sending.', ScheduledCount);
                end;
            }
            action("Check Components")
            {
                ApplicationArea = All;
                Caption = 'Check Components';
                ToolTip = 'Checks the components of the message.';

                trigger OnAction()
                var
                    CmpText: Text;
                    Instr: InStream;
                    LineText: Text;
                begin
                    Rec.CalcFields(Components);
                    if not Rec.Components.HasValue() then
                        exit;
                    Rec.Components.CreateInStream(Instr);
                    Clear(CmpText);
                    while not Instr.EOS() do begin
                        Instr.ReadText(LineText);
                        CmpText += LineText;
                    end;
                    Message(CmpText);
                end;
            }
            action("Process Queue")
            {
                ApplicationArea = All;
                Caption = 'Process Queue';
                ToolTip = 'Processes the queue.';

                trigger OnAction()
                var
                    Dispatcher: Codeunit "WA Dispatcher";
                begin
                    Dispatcher.ProcessMsgQueue();
                end;
            }
            action("Reset")
            {
                ApplicationArea = All;
                Caption = 'Reset';
                ToolTip = 'Resets the queue.';

                trigger OnAction()
                begin
                    Rec."Retry Count" := 0;
                    Rec."Error Message" := '';
                    Rec."Message Status" := Rec."Message Status"::Pending;
                    Rec.Modify();
                end;
            }
        }
    }
}
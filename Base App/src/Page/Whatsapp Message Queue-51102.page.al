namespace SarinAnalytics;

page 51102 "WhatsApp Message Queue"
{
    PageType = List;
    AdditionalSearchTerms = 'WA Message Queue, WA Msg';
    SourceTable = "WhatsApp Message Queue";
    AccessByPermission = tabledata "WhatsApp Message Queue" = R;
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting("Entry No.") order(descending);
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Entry No."; Rec."Entry No.") { }
                field("Template Name"; Rec."Template Name") { }
                field("Recipient Phone Number"; Rec."Recipient Phone Number") { }
                field("Language Code"; Rec."Language Code") { }
                field("Components"; Rec."Components") { }
                field("Date Created"; Rec."Date Created") { }
                field("Message Status"; Rec."Message Status")
                {
                    ToolTip = 'Sent means WhatsApp accepted the request. A payment or billing block is stored as Failed, with the reason in Error Message and on WhatsApp Logs.';
                }
                field("Error Message"; Rec."Error Message")
                {
                    ToolTip = 'WhatsApp error text for the latest failed attempt, including payment error 131042 and a blocked account health check.';
                }
                field("Retry Count"; Rec."Retry Count") { }
                field("Attempt Count"; Rec."Attempt Count") { }
                field("Last Attempt At"; Rec."Last Attempt At") { }
                field("Last Error At"; Rec."Last Error At") { }
                field("Processing Started At"; Rec."Processing Started At") { }
                field("Processing Worker Id"; Rec."Processing Worker Id") { }
                field("Scheduled At"; Rec."Scheduled At") { }
                field("Next Attempt At"; Rec."Next Attempt At") { }
                field("Scheduled By"; Rec."Scheduled By") { }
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
                    WASetup: Record "WhatsApp Setup";
                begin
                    WASetup.GetDefault(WASetup);
                    if WASetup."Dispatch Method" = WASetup."Dispatch Method"::"Task Scheduler" then
                        Error('Process Queue is disabled when Dispatch Method is Task Scheduler. Use Schedule Send instead.');
                    Dispatcher.ProcessMsgQueue();
                end;
            }
            action("Reset")
            {
                ApplicationArea = All;
                Caption = 'Reset';
                ToolTip = 'Resets the queue.';

                trigger OnAction()
                var
                    QueueState: Codeunit "WA Queue State Mgt";
                begin
                    QueueState.ResetMessageForRetry(Rec);
                end;
            }
            action("Cancel")
            {
                ApplicationArea = All;
                Caption = 'Cancel';
                ToolTip = 'Cancels the queue.';

                trigger OnAction()
                var
                    QueueState: Codeunit "WA Queue State Mgt";
                begin
                    QueueState.MarkSendFailure(Rec."Entry No.", 'Cancelled By User');
                end;
            }
        }
    }
}
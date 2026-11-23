namespace SarinAnalytics;

permissionset 51100 "Wa Admin"
{
    Assignable = true;
    Caption = 'WhatsApp Admin';

    Permissions =
        tabledata "WhatsApp Setup" = RIMD,
        tabledata "WhatsApp Message Queue" = RIMD,
        tabledata "WhatsApp Log" = RIMD,
        tabledata "WhatsApp Templates" = RIMD,
        tabledata "Wa Media" = RIMD,
        tabledata "Wa Media Staging" = RIMD,

        table "WhatsApp Setup" = X,
        table "WhatsApp Message Queue" = X,
        table "WhatsApp Log" = X,
        table "WhatsApp Templates" = X,
        table "Wa Media" = X,
        table "Wa Media Staging" = X,

        page "WhatsApp Setup" = X,
        page "WhatsApp Templates" = X,
        page "WhatsApp Message Queue" = X,
        page "WhatsApp Logs" = X,
        page "Wa Media" = X,
        page "Wa Staging Media List" = X,

        codeunit "WhatsApp Mgmt" = X,
        codeunit "WA Dispatcher" = X,
        codeunit "Logger" = X,
        codeunit "WhatsApp Service" = X,
        codeunit "Send Taskscheduler" = X,
        codeunit "Send Taskscheduler Err" = X,
        codeunit "Installation Event" = X,
        codeunit "Media Cleanup" = X,
        codeunit "Upload Staged Media Task" = X,
        codeunit "Upload Staged Media Task Err" = X,
        codeunit "WA Setup Validator" = X,
        codeunit "WA Queue State Mgt" = X,
        codeunit "WA Queue Processor" = X,
        codeunit "WA Media Mgt" = X,
        codeunit "WA Api Error" = X;
}

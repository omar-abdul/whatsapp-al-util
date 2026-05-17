namespace SarinAnalytics;

permissionset 51100 "Wa Admin"
{
    Assignable = true;
    Caption = 'Whatsapp Admin';

    Permissions =
        tabledata "Whatsapp Setup" = RIMD,
        tabledata "Whatsapp Message Queue" = RIMD,
        tabledata "Whatsapp Log" = RIMD,
        tabledata "Whatsapp Templates" = RIMD,
        tabledata "Wa Media" = RIMD,
        tabledata "Wa Media Staging" = RIMD,

        table "Whatsapp Setup" = X,
        table "Whatsapp Message Queue" = X,
        table "Whatsapp Log" = X,
        table "Whatsapp Templates" = X,
        table "Wa Media" = X,
        table "Wa Media Staging" = X,

        page "Whatsapp Setup" = X,
        page "Whatsapp Templates" = X,
        page "Whatsapp Message Queue" = X,
        page "Whatsapp Logs" = X,
        page "Wa Media" = X,
        page "Wa Staging Media List" = X,

        codeunit "Whatsapp Mgmt" = X,
        codeunit "WA Dispatcher" = X,
        codeunit "Logger" = X,
        codeunit "Whatsapp Service" = X,
        codeunit "Send Taskscheduler" = X,
        codeunit "Send Taskscheduler Err" = X,
        codeunit "Installation Event" = X,
        codeunit "Media Cleanup" = X,
        codeunit "Upload Staged Media Task" = X,
        codeunit "Upload Staged Media Task Err" = X;
}

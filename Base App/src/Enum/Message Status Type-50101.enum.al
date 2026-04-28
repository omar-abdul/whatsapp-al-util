namespace SarinAnalytics;

enum 51101 "Message Status Type"
{
    Extensible = true;
    Caption = 'Message Status Type';

    value(0; Pending)
    {
        Caption = 'Pending';
    }
    value(1; Sent)
    {
        Caption = 'Sent';
    }
    value(2; Delivered)
    {
        Caption = 'Delivered';
    }
    value(3; Failed)
    {
        Caption = 'Failed';
    }
    value(4; "On Hold")
    {
        Caption = 'On Hold';
    }
    value(5; Incomplete)
    {
        Caption = 'Incomplete';
    }
    value(6; Processing)
    {
        Caption = 'Processing';
    }
}
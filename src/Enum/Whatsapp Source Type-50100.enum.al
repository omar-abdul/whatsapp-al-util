namespace SarinAnalytics;

enum 51100 "Whatsapp Source Type"
{
    Extensible = true;
    Caption = 'Whatsapp Source Type';

    value(0; Customer)
    {
        Caption = 'Customer';
    }
    value(1; Vendor)
    {
        Caption = 'Vendor';
    }

    value(3; Other)
    {
        Caption = 'Other';
    }
}
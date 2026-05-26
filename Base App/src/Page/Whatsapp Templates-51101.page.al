namespace SarinAnalytics;

page 51101 "WhatsApp Templates"
{
    PageType = List;
    SourceTable = "WhatsApp Templates";
    AccessByPermission = tabledata "WhatsApp Templates" = R;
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
            repeater(list)
            {
                field("Template ID"; Rec."Template ID") { }
                field("Template Name"; Rec."Template Name") { }
                field(Category; Rec.Category) { }
                field("Language Code"; Rec."Language Code") { }
                field(Status; Rec.Status) { }
                field("Parameter Format"; Rec."Parameter Format") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Sync)
            {
                ApplicationArea = All;

                CaptionML = ENU = 'Sync Templates',
                            DAN = 'Synk templater',
                            NLD = 'Synchroon templaten',
                            DEU = 'Vorlagen synchronisieren',
                            FRA = 'Synchroniser les modèles',
                            ITA = 'Sincronizza i modelli',
                            ESP = 'Sincronizar plantillas';
                AboutTextML = ENU = 'Sync the templates from the WhatsApp API',
                            DAN = 'Synk templater fra WhatsApp API',
                            NLD = 'Synchroon templaten vanaf WhatsApp API',
                            DEU = 'Vorlagen aus WhatsApp API synchronisieren',
                            FRA = 'Synchroniser les modèles depuis WhatsApp API',
                            ITA = 'Sincronizza i modelli da WhatsApp API',
                            ESP = 'Sincronizar plantillas desde WhatsApp API';
                Image = Refresh;

                trigger OnAction()
                var
                    WhatsAppMgt: Codeunit "WhatsApp Mgmt";
                begin
                    if WhatsAppMgt.SyncTemplates() then
                        Message('Templates synced successfully.')
                    else
                        Message('Templates sync failed. Check WhatsApp Logs for details.');
                end;
            }
        }
    }
}
namespace SarinAnalytics;

page 51101 "Whatsapp Templates"
{
    PageType = List;
    SourceTable = "Whatsapp Templates";
    AccessByPermission = tabledata "Whatsapp Templates" = R;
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
                AboutTextML = ENU = 'Sync the templates from the Whatsapp API',
                            DAN = 'Synk templater fra Whatsapp API',
                            NLD = 'Synchroon templaten vanaf Whatsapp API',
                            DEU = 'Vorlagen aus Whatsapp API synchronisieren',
                            FRA = 'Synchroniser les modèles depuis Whatsapp API',
                            ITA = 'Sincronizza i modelli da Whatsapp API',
                            ESP = 'Sincronizar plantillas desde Whatsapp API';
                Image = Refresh;

                trigger OnAction()
                var
                    WhatsappMgt: Codeunit "Whatsapp Mgmt";
                begin
                    if WhatsappMgt.SyncTemplates() then
                        Message('Templates synced successfully.')
                    else
                        Message('Templates sync failed. Check WhatsApp Logs for details.');
                end;
            }
        }
    }
}
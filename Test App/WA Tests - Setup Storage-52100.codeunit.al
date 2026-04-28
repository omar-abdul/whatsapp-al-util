namespace DefaultPublisher.TestApp;

codeunit 52100 "WA Tests - Setup Storage"
{
    Subtype = Test;
    TestIsolation = Function;

    [Test]
    procedure SetupInsertWithBlankCodeDefaultsToDefault()
    var
        WhatsappSetup: Record "Whatsapp Setup";
    begin
        Initialize();

        WhatsappSetup.Init();
        WhatsappSetup.Insert(true);

        if not WhatsappSetup.Get('DEFAULT') then
            Error('Expected setup code DEFAULT to exist.');
    end;

    [Test]
    procedure SetupCodeCannotBeChangedAfterInsert()
    var
        WhatsappSetup: Record "Whatsapp Setup";
    begin
        EnsureSetup();

        WhatsappSetup.Get('DEFAULT');
        asserterror WhatsappSetup.Validate("Code", 'ALT');
    end;

    [Test]
    procedure SetupStorageRoundTripForPhoneAndBusinessId()
    var
        WhatsappSetup: Record "Whatsapp Setup";
        PhoneNumberId: Text[100];
        WhatsappBusinessId: Text[100];
    begin
        EnsureSetup();
        WhatsappSetup.Get('DEFAULT');

        WhatsappSetup.SetPhoneNumberID('1234567890');
        WhatsappSetup.SetWhatsappBusinessID('9876543210');

        WhatsappSetup.GetPhoneNumberID(PhoneNumberId);
        WhatsappSetup.GetWhatsappBusinessID(WhatsappBusinessId);

        if PhoneNumberId <> '1234567890' then
            Error('PhoneNumberID round-trip failed.');

        if WhatsappBusinessId <> '9876543210' then
            Error('WhatsappBusinessID round-trip failed.');
    end;

    [Test]
    procedure SetupGettersReturnEmptyValuesWhenStorageSetEmpty()
    var
        WhatsappSetup: Record "Whatsapp Setup";
        PhoneNumberId: Text[100];
        WhatsappBusinessId: Text[100];
        ApiKey: SecretText;
    begin
        EnsureSetup();
        WhatsappSetup.Get('DEFAULT');

        WhatsappSetup.SetPhoneNumberID('');
        WhatsappSetup.SetWhatsappBusinessID('');
        WhatsappSetup.SetApiKey(SecretText.SecretStrSubstNo(''));

        WhatsappSetup.GetPhoneNumberID(PhoneNumberId);
        WhatsappSetup.GetWhatsappBusinessID(WhatsappBusinessId);
        WhatsappSetup.GetApiKey(ApiKey);

        if PhoneNumberId <> '' then
            Error('Expected empty PhoneNumberID when storage is unset.');
        if WhatsappBusinessId <> '' then
            Error('Expected empty WhatsappBusinessID when storage is unset.');
        if ApiKey <> SecretText.SecretStrSubstNo('') then
            Error('Expected empty API key when storage is unset.');
    end;

    local procedure Initialize()
    begin
        ClearSetup();
    end;

    local procedure EnsureSetup()
    var
        WhatsappSetup: Record "Whatsapp Setup";
    begin
        Initialize();
        WhatsappSetup.Init();
        WhatsappSetup.Insert(true);
    end;

    local procedure ClearSetup()
    var
        WhatsappSetup: Record "Whatsapp Setup";
    begin
        WhatsappSetup.DeleteAll();
    end;
}

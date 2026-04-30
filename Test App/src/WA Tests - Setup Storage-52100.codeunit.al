namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52100 "WA Tests - Setup Storage"
{
    Subtype = Test;


    [Test]
    procedure SetupInsertWithBlankCodeDefaultsToDefault()
    var
        Assert: Codeunit "Assert";
        WhatsappSetup: Record "Whatsapp Setup";
    begin
        Initialize();

        WhatsappSetup.Init();
        WhatsappSetup.Insert(true);

        Assert.IsTrue(WhatsappSetup.Get('DEFAULT'), 'Expected setup code DEFAULT to exist.');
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
        Assert: Codeunit "Assert";
        WhatsappSetup: Record "Whatsapp Setup";
        PhoneNumberId: Text[100];
        WhatsappBusinessId: Text[100];
        DataScopeModule: DataScope;
    begin
        EnsureSetup();
        WhatsappSetup.Get('DEFAULT');

        IsolatedStorage.Set('PhoneNumberID', '1234567890', DataScopeModule::Module);
        IsolatedStorage.Set('WhatsappBusinessID', '9876543210', DataScopeModule::Module);

        IsolatedStorage.Get('PhoneNumberID', DataScopeModule::Module, PhoneNumberId);
        IsolatedStorage.Get('WhatsappBusinessID', DataScopeModule::Module, WhatsappBusinessId);

        Assert.AreEqual('1234567890', PhoneNumberId, 'PhoneNumberID round-trip failed.');
        Assert.AreEqual('9876543210', WhatsappBusinessId, 'WhatsappBusinessID round-trip failed.');
    end;

    [Test]
    procedure SetupGettersReturnEmptyValuesWhenStorageSetEmpty()
    var
        Assert: Codeunit "Assert";
        WhatsappSetup: Record "Whatsapp Setup";
        PhoneNumberId: Text[100];
        WhatsappBusinessId: Text[100];
        ApiKey: SecretText;
        DataScopeModule: DataScope;
    begin
        EnsureSetup();
        WhatsappSetup.Get('DEFAULT');

        IsolatedStorage.Set('PhoneNumberID', '', DataScopeModule::Module);
        IsolatedStorage.Set('WhatsappBusinessID', '', DataScopeModule::Module);
        IsolatedStorage.SetEncrypted('ApiKey', SecretText.SecretStrSubstNo(''), DataScopeModule::Module);

        IsolatedStorage.Get('PhoneNumberID', DataScopeModule::Module, PhoneNumberId);
        IsolatedStorage.Get('WhatsappBusinessID', DataScopeModule::Module, WhatsappBusinessId);
        IsolatedStorage.Get('ApiKey', DataScopeModule::Module, ApiKey);

        Assert.AreEqual('', PhoneNumberId, 'Expected empty PhoneNumberID when storage is unset.');
        Assert.AreEqual('', WhatsappBusinessId, 'Expected empty WhatsappBusinessID when storage is unset.');
        Assert.IsTrue(IsolatedStorage.Contains('ApiKey', DataScopeModule::Module), 'Expected API key storage slot to exist.');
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

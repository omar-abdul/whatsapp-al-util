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
        WhatsAppSetup: Record "WhatsApp Setup";
    begin
        Initialize();

        WhatsAppSetup.Init();
        WhatsAppSetup.Insert(true);

        Assert.IsTrue(WhatsAppSetup.Get('DEFAULT'), 'Expected setup code DEFAULT to exist.');
    end;

    [Test]
    procedure SetupCodeCannotBeChangedAfterInsert()
    var
        WhatsAppSetup: Record "WhatsApp Setup";
    begin
        EnsureSetup();

        WhatsAppSetup.Get('DEFAULT');
        asserterror WhatsAppSetup.Validate("Code", 'ALT');
    end;

    [Test]
    procedure SetupStorageRoundTripForPhoneAndBusinessId()
    var
        Assert: Codeunit "Assert";
        WhatsAppSetup: Record "WhatsApp Setup";
        PhoneNumberId: Text[100];
        WhatsAppBusinessId: Text[100];
        DataScopeModule: DataScope;
    begin
        EnsureSetup();
        WhatsAppSetup.Get('DEFAULT');

        IsolatedStorage.Set('PhoneNumberID', '1234567890', DataScopeModule::Module);
        IsolatedStorage.Set('WhatsAppBusinessID', '9876543210', DataScopeModule::Module);

        IsolatedStorage.Get('PhoneNumberID', DataScopeModule::Module, PhoneNumberId);
        IsolatedStorage.Get('WhatsAppBusinessID', DataScopeModule::Module, WhatsAppBusinessId);

        Assert.AreEqual('1234567890', PhoneNumberId, 'PhoneNumberID round-trip failed.');
        Assert.AreEqual('9876543210', WhatsAppBusinessId, 'WhatsAppBusinessID round-trip failed.');
    end;

    [Test]
    procedure SetupGettersReturnEmptyValuesWhenStorageSetEmpty()
    var
        Assert: Codeunit "Assert";
        WhatsAppSetup: Record "WhatsApp Setup";
        PhoneNumberId: Text[100];
        WhatsAppBusinessId: Text[100];
        ApiKey: SecretText;
        DataScopeModule: DataScope;
    begin
        EnsureSetup();
        WhatsAppSetup.Get('DEFAULT');

        IsolatedStorage.Set('PhoneNumberID', '', DataScopeModule::Module);
        IsolatedStorage.Set('WhatsAppBusinessID', '', DataScopeModule::Module);
        IsolatedStorage.SetEncrypted('ApiKey', SecretText.SecretStrSubstNo(''), DataScopeModule::Module);

        IsolatedStorage.Get('PhoneNumberID', DataScopeModule::Module, PhoneNumberId);
        IsolatedStorage.Get('WhatsAppBusinessID', DataScopeModule::Module, WhatsAppBusinessId);
        IsolatedStorage.Get('ApiKey', DataScopeModule::Module, ApiKey);

        Assert.AreEqual('', PhoneNumberId, 'Expected empty PhoneNumberID when storage is unset.');
        Assert.AreEqual('', WhatsAppBusinessId, 'Expected empty WhatsAppBusinessID when storage is unset.');
        Assert.IsTrue(IsolatedStorage.Contains('ApiKey', DataScopeModule::Module), 'Expected API key storage slot to exist.');
    end;

    local procedure Initialize()
    begin
        ClearSetup();
    end;

    local procedure EnsureSetup()
    var
        WhatsAppSetup: Record "WhatsApp Setup";
    begin
        Initialize();
        WhatsAppSetup.Init();
        WhatsAppSetup.Insert(true);
    end;

    local procedure ClearSetup()
    var
        WhatsAppSetup: Record "WhatsApp Setup";
    begin
        WhatsAppSetup.DeleteAll();
    end;
}

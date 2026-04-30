namespace DefaultPublisher.TestApp;

using SarinAnalytics;
using System.TestLibraries.Utilities;

codeunit 52128 "WA Tests - Enum Status"
{
    Subtype = Test;


    [Test]
    procedure MessageStatusValuesPersistOnQueueRecord()
    begin
        Initialize();
        AssertStatusRoundTrip(Enum::"Message Status Type"::Pending);
        AssertStatusRoundTrip(Enum::"Message Status Type"::Sent);
        AssertStatusRoundTrip(Enum::"Message Status Type"::Delivered);
        AssertStatusRoundTrip(Enum::"Message Status Type"::Failed);
        AssertStatusRoundTrip(Enum::"Message Status Type"::"On Hold");
        AssertStatusRoundTrip(Enum::"Message Status Type"::Incomplete);
        AssertStatusRoundTrip(Enum::"Message Status Type"::Processing);
    end;

    local procedure Initialize()
    var
        Queue: Record "Whatsapp Message Queue";
    begin
        Queue.DeleteAll();
    end;

    local procedure AssertStatusRoundTrip(ExpectedStatus: Enum "Message Status Type")
    var
        Assert: Codeunit "Assert";
        Queue: Record "Whatsapp Message Queue";
        OutStr: OutStream;
    begin
        Queue.Init();
        Queue."Reciepient Phone Number" := '971500999999';
        Queue."Template Name" := 'status_test';
        Queue."Language Code" := 'en';
        Queue.Components.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"x":1}');
        Queue."Date Created" := Today();
        Queue."Message Status" := ExpectedStatus;
        Queue.Insert(true);

        Queue.Get(Queue."Entry No.");
        Assert.AreEqual(ExpectedStatus, Queue."Message Status", StrSubstNo('Expected status %1 but got %2.', Format(ExpectedStatus), Format(Queue."Message Status")));
    end;
}

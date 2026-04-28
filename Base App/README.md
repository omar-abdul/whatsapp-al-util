# WhatsApp Utilities Extension (AL) - Developer Guide

This app is a **developer utility layer** for Business Central AL extensions that need WhatsApp integration.

It is intentionally focused on:

- abstracting WhatsApp Graph API complexity
- exposing reusable queue/send/media helper procedures
- supporting template-based messaging flows

It is **not** designed to be a full end-user WhatsApp product in the BC UI. The pages included are mainly for setup, monitoring, and operations.

Primary integration surface:

- Codeunit `51100 "Whatsapp Mgmt"` (public procedures used by dependent extensions)

---

## 1) Project Navigation

The `src` folder is organized by AL object type:

- `src/Codeunit` - business logic, API calls, dispatch/scheduling
- `src/Table` - persisted setup, queue, logs, templates, media tracking
- `src/Page` - UI and actions for setup/monitoring/operations
- `src/Enum` - status/source enums

### Key Objects

#### Core Logic
- `src/Codeunit/Whatsapp Mgmt-51100.codeunit.al`
  - Public entry points for message queueing, direct send, media upload/download
- `src/Codeunit/Whatsapp Service-51103.codeunit.al`
  - Low-level HTTP calls to Graph API (internal helper layer)
- `src/Codeunit/Dispatcher-51101.codeunit.al`
  - Bulk queue processing (job queue) and task scheduling helpers
- `src/Codeunit/Send Taskscheduler-51104.codeunit.al`
  - Single-record task scheduler execution
- `src/Codeunit/Send Taskscheduler Err-51105.codeunit.al`
  - Task scheduler error callback / retry handling
- `src/Codeunit/Logger-51102.codeunit.al`
  - Writes records to WhatsApp log table
- `src/Codeunit/Media Cleanup-51107.codeunit.al`
  - Deletes media records older than 30 days
- `src/Codeunit/Installation Event-51106.codeunit.al`
  - Creates/enables recurring cleanup job on first install per company

#### Data Tables
- `src/Table/Whatsapp Setup-51100.table.al`
- `src/Table/Whatsapp Message Queue-51101.table.al`
- `src/Table/Whatsapp Log-51102.table.al`
- `src/Table/Whatsapp Templates-51103.table.al`
- `src/Table/Wa Media-51104.table.al`

#### Pages
- `src/Page/Whatsapp Setup-51100.page.al`
- `src/Page/Whatsapp Message Queue-51102.page.al`
- `src/Page/Whatsapp Templates-51101.page.al`
- `src/Page/Whatsapp Logs-51103.page.al`
- `src/Page/Wa Media-51104.page.al`

---

## 2) Runtime Behavior (Dispatch Modes)

Dispatch mode is configured in `Whatsapp Setup`:

- `Job Queue`
  - Bulk processing is handled by codeunit `WA Dispatcher` via job queue entry.
- `Task Scheduler`
  - User-controlled scheduling:
    - per-record scheduling through `Whatsapp Mgmt.Send(...)`
    - bulk scheduling through page action `Schedule Send` on `Whatsapp Message Queue`

Maintenance scheduling:
- Daily media retention cleanup is handled by codeunit `Media Cleanup`
- Install codeunit creates the Job Queue entry on first install

---

## 3) Setup Checklist

Open page `Whatsapp Setup` and configure:

- `API URL` (for Graph API base URL)
- `API Version` (default: `v25.0`)
- `Phone Number ID` (stored in isolated storage)
- `Whatsapp Business ID` (stored in isolated storage)
- `API Key` (stored encrypted in isolated storage)
- `Dispatch Method`
- `Retry Attempts`

Notes:
- Setup auto-creates default record (`Code = DEFAULT`) on open.
- Changing `Dispatch Method` triggers job queue wiring logic.
- On first app install, a daily job queue for media cleanup is created/enabled.

---

## 4) Public API for Other Extensions

Use codeunit:

```al
var
    WAMgmt: Codeunit "Whatsapp Mgmt";
```

### 4.1 Queue a Message (Standard)

Procedure:

```al
InsertMessageQueue(
    Reciepent: Text;
    TemplateName: Text;
    LanguageCode: Code[10];
    Components: Text;
    ReferenceNo: Code[30];
    ReferenceType: Text[50];
    TableNo: Integer
): Boolean
```

What it does:
- Inserts a `Pending` row in `Whatsapp Message Queue`
- Stores `Components` JSON text in BLOB
- Initializes retry and error fields
- Stores reference metadata for downstream traceability

Example:

```al
var
    WAMgmt: Codeunit "Whatsapp Mgmt";
    Ok: Boolean;
    ComponentsJson: Text;
begin
    ComponentsJson := '[{"type":"body","parameters":[{"type":"text","text":"John"}]}]';
    Ok := WAMgmt.InsertMessageQueue(
        '2547XXXXXXXX',
        'order_update',
        'en',
        ComponentsJson,
        'SO-1001',
        'Sales Order',
        Database::"Sales Header");
end;
```

### 4.2 Queue a Message (With Staged Media)

Procedure:

```al
InsertMessageQueue(
    Reciepent: Text;
    TemplateName: Text;
    LanguageCode: Code[10];
    Components: Text;
    ReferenceNo: Code[30];
    ReferenceType: Text[50];
    TableNo: Integer;
    WithMedia: Boolean;
    StagedMediaRecId: RecordId
): Boolean
```

What it does:
- Inserts queue row as `Incomplete` when `WithMedia = true`
- Links staging record to the exact queue entry
- Schedules `Upload Staged Media Task` to replace placeholder media IDs

### 4.3 Schedule Single Queue Record (Task Scheduler Mode)

Procedure:

```al
Send(WAmsg: Record "Whatsapp Message Queue")
```

What it does:
- If setup `Dispatch Method = Task Scheduler`, schedules send for that record
- If mode is `Job Queue`, method exits (job queue handles processing)

Example:

```al
var
    WAMgmt: Codeunit "Whatsapp Mgmt";
    QueueRec: Record "Whatsapp Message Queue";
begin
    if QueueRec.Get(EntryNo) then
        WAMgmt.Send(QueueRec);
end;
```

### 4.4 Send Immediately (Bypass Queue)

Procedure:

```al
SendMessageTypeIndividual(Reciepent: Text; TemplateName: Text; LanguageCode: Code[10]; Components: Text; var StatusResponse: Text; var WAId: Text): Boolean
```

Returns:
- `true` if API call succeeds
- `false` on handled failure; error text is returned in `StatusResponse`

Example:

```al
var
    WAMgmt: Codeunit "Whatsapp Mgmt";
    StatusResponse: Text;
    WAId: Text;
    Ok: Boolean;
    ComponentsJson: Text;
begin
    ComponentsJson := '[{"type":"body","parameters":[{"type":"text","text":"Jane"}]}]';
    Ok := WAMgmt.SendMessageTypeIndividual('2547XXXXXXXX', 'welcome_template', 'en', ComponentsJson, StatusResponse, WAId);
    if not Ok then
        Message('Send failed: %1', StatusResponse);
end;
```

### 4.5 Upload Media

Procedure:

```al
UploadFile(FileInstream: InStream; Ext: Text; ReferenceNo: Code[30]): Text
```

Returns:
- Graph `MediaId` on success

Also:
- Logs upload event
- Creates row in `Wa Media` table

Example:

```al
var
    WAMgmt: Codeunit "Whatsapp Mgmt";
    TempBlob: Codeunit "Temp Blob";
    OutS: OutStream;
    InS: InStream;
    MediaId: Text;
begin
    TempBlob.CreateOutStream(OutS);
    OutS.WriteText('sample file content');
    TempBlob.CreateInStream(InS);
    MediaId := WAMgmt.UploadFile(InS, 'txt', 'SO-1001');
end;
```

### 4.6 Stage Media Blob

Procedure:

```al
UploadMediaStaging(var Placeholder: Text; FileInstream: Instream; ReferenceNo: Code[30]; FileExt: Text): RecordId
```

What it does:
- Stores file binary in staging table
- Returns staging `RecordId` for queue-with-media workflows
- Uses `Placeholder` replacement pattern for template header media references

### 4.7 Download Media (Retrieve URL + Download Binary)

Procedure:

```al
DownloadMedia(MediaId: Text; MediaType: Text)
```

What it does:
- Calls Graph `GET /{version}/{media-id}?phone_number_id=...` to get temporary URL
- Calls Graph URL with bearer token to download binary
- Immediately prompts user download using `DownloadFromStream`

Usually called from page action on `Wa Media`, but can also be called from your own extension logic.

---

## 5) UI Operations

### `Whatsapp Message Queue` page
- Browse queue operational status, retries, diagnostics
- Action `Schedule Send`:
  - Schedules all pending queue items when mode is `Task Scheduler`
- Action `Process Queue`:
  - Intended for operational control in `Job Queue` mode
- Action `Reset`:
  - Intended for controlled retry recovery from failed states

### `Whatsapp Templates` page
- Action `Sync Templates`:
  - Pulls templates from Graph API
  - Refreshes local `Whatsapp Templates` table

### `Wa Media` page
- Shows media records and remaining days to 30-day retention
- Action `Download` downloads selected media record from Graph API

### `Whatsapp Logs` page
- Operational logs for send/upload/sync activity

UI pages are support/ops surfaces. The primary consumption model remains code-level integration from other AL extensions.

---

## 6) Data Contracts and Formatting

### Components JSON
`SendMessageTypeIndividual` expects `Components` as JSON array text.

Valid pattern:

```json
[{"type":"body","parameters":[{"type":"text","text":"Value"}]}]
```

If invalid JSON is passed, send fails with:
- `Invalid components JSON payload. Expected a JSON array.`

### Queue Status
Enum `Message Status Type`:
- `Pending`
- `Sent`
- `Delivered`
- `Failed`
- `On Hold`
- `Incomplete`
- `Processing`

---

## 7) Retry and Error Handling

- Queue rows track:
  - `Retry Count`
  - `Attempt Count`
  - `Error Message`
  - `Message Status`
  - `Last Attempt At`
  - `Last Error At`
  - `Processing Started At`
  - `Processing Worker Id`
  - `Scheduled At`
  - `Next Attempt At`
  - `Scheduled By`
- `Job Queue` bulk and `Task Scheduler` single-record flows use centralized claim/finalize logic.
- `Retry Count` represents retry budget consumption.
- `Attempt Count` represents number of actual processing attempts started.
- Retry delay uses bounded exponential backoff + jitter.

---

## 8) Integration Pattern (Recommended)

For most business extensions:

1. Build components JSON in your domain logic.
2. Call `InsertMessageQueue(...)`.
3. Depending on setup mode:
   - `Job Queue` mode: let scheduler process automatically.
   - `Task Scheduler` mode:
     - call `Send(queueRec)` for explicit single-record schedule, or
     - use queue page action for bulk schedule.

This keeps your domain extension decoupled from direct HTTP/API concerns.

---

## 9) Important Notes for Developers

- Parameter name uses `Reciepent` (spelling in current public signature). Keep callsites consistent with signature.
- Internal procedures (`internal procedure`) are module-scoped helpers; external integrations should call public methods on `Whatsapp Mgmt`.
- Secrets are stored via isolated storage; do not duplicate sensitive storage in custom code unless required.
- Prefer queue-based flows over direct send in production business logic.
- Treat this app as an integration utility library, not a full user-facing product.

---

## 10) Installed Job Queue Behavior

On first install per company (`Installation Event` codeunit):

- The app searches for an existing `Job Queue Entry` running codeunit `Media Cleanup`.
- If found and `On Hold`, it is switched to `Ready`.
- If not found, it creates a new recurring job:
  - Object: `Codeunit::"Media Cleanup"`
  - Description: `WhatsApp Media Cleanup (Daily)`
  - Runs on all weekdays
  - Recurrence: `1440` minutes (24 hours)

`Media Cleanup` removes rows from `Wa Media` where:
- `Date Uploaded <= CalcDate('<-30D>', Today())`

It also logs a summary message in `Whatsapp Log`.

---

## 11) How To Create and Run Tests (Business Central AL)

This project currently does not include test codeunits. The recommended approach is a separate **test app** that depends on this extension.

### 11.1 Create a Test App

1. Create a new AL project (for example, `Whatsapp Extension Tests`).
2. In test app `app.json`:
   - set `"test": true`
   - add dependency on this extension (same publisher/name/version range)
   - add dependency on Microsoft test libraries for your target runtime.
3. Add a test codeunit with `Subtype = Test`.

Minimal pattern:

```al
codeunit 80100 "WA Extension Tests"
{
    Subtype = Test;

    [Test]
    procedure QueueMessage_CreatesPendingRecord()
    var
        WAMgmt: Codeunit "Whatsapp Mgmt";
        Queue: Record "Whatsapp Message Queue";
        Ok: Boolean;
    begin
        Ok := WAMgmt.InsertMessageQueue(
            '254700000000',
            'test_template',
            'en',
            '[]',
            'TEST-REF',
            'Test',
            Database::"Whatsapp Message Queue");
        if not Ok then
            Error('InsertMessageQueue returned false.');

        Queue.SetRange("Reciepient Phone Number", '254700000000');
        Queue.SetRange("Template Name", 'test_template');
        if not Queue.FindFirst() then
            Error('Expected queue record was not created.');

        if Queue."Message Status" <> Queue."Message Status"::Pending then
            Error('Expected Pending status.');
    end;
}
```

### 11.2 Typical Test Cases For This Extension

- Setup record initializes correctly (`Code = DEFAULT`).
- `InsertMessageQueue` creates pending row with retry `0`.
- `WithMedia` queue flow transitions `Incomplete -> Pending` after upload task.
- `Send` schedules only in `Task Scheduler` mode.
- `SchedulePendingBulk` schedules expected records.
- Claim logic prevents duplicate processing for the same queue record.
- `UploadFile` writes `Wa Media` tracking row (mock/external dependency aware).
- `Media Cleanup` deletes records older than 30 days.

### 11.3 Run Tests

In Business Central:

1. Publish and install the **main app**.
2. Publish and install the **test app**.
3. Open **Test Tool** page.
4. Select your test codeunits/suite.
5. Run all or selected tests.
6. Review failures and stack traces from Test Tool output.

From VS Code (common flow):

- Download symbols
- Publish main app
- Publish test app
- Run tests from Test Tool in BC client

---

## 12) How To Apply This Extension

For deployment in a target environment:

1. Build package (`.app`) from this project.
2. Publish/install the extension in the target company.
3. Open `Whatsapp Setup` and configure:
   - API URL
   - API Version
   - Phone Number ID
   - WhatsApp Business ID
   - API Key
   - Dispatch Method
   - Retry Attempts
4. Verify automation:
   - Job queue entry for `WA Dispatcher` exists/ready if using Job Queue mode.
   - Job queue entry for `Media Cleanup` exists and is ready (created on first install).
5. Smoke test:
   - Sync templates
   - Queue one test message
   - Send/schedule according to selected dispatch mode
   - Upload and download one media file
   - Check logs and queue statuses

## 13) Production Readiness Checklist

Before production go-live, verify:

- job queue bootstrapping works on first install and upgrades
- Task Scheduler error-path rescheduling creates executable tasks (not only metadata updates)
- debug `Message(...)` calls are removed from server/API code paths
- upload MIME/content-type handling matches file extension/media type
- permission sets are defined and tested for least privilege
- privacy/EULA/help metadata is completed in `app.json`
- logging/retention policy for phone numbers and payload diagnostics is defined
- concurrency recovery runbook exists (for stuck `Processing` records, scheduler failures, retries)

For AppSource/public distribution, keep this repo accompanied by:
- permission sets
- a test app with automated coverage
- deployment notes/versioning in release pipeline
- license and governance docs (for example MIT `LICENSE`, contribution and support policy)

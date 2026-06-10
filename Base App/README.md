# WhatsApp Util (Base App) for Business Central

A reusable platform-layer AL extension for Microsoft Dynamics 365 Business Central to orchestrate, stage, queue, and deliver WhatsApp notifications via the official Meta Graph API.

This app is designed as a **pure utility platform**. It does not contain any business-specific logic, hardcoded template maps, or document events. It acts as the pipeline engine; you implement your own business rules, event triggers, and PDF report generation in a separate implementing extension.

---

## 1) Core Architecture & Capabilities

Instead of executing direct HTTP calls during sensitive Business Central transaction postings, this utility implements an asynchronous queuing database pattern to avoid performance bottlenecks:

```
[Your Implementing App] 
     │
     ├── 1. Generates File Stream or Payload parameters
     ├── 2. Stages Media ────► [Wa Media Staging] (Temporary Blob Container)
     └── 3. Queues ──────────► [WhatsApp Message Queue] (Stage: Incomplete)
                                    │
                                    ├─── 4. Base App Worker processes Media Staging
                                    ├─── 5. Uploads to Meta, acquires Media ID 
                                    ├─── 6. Swaps placeholders & marks Ready
                                    ▼
                             [Pending Message Execution]
                                    │
                                    └─── 7. Dispatcher schedules & sends to Meta API
```

### Supported Features
* **Double-Stage Queuing**: Isolates Business Central table locks from web-service latency.
* **Staged Media Pipeline**: Generates random placeholder tokens, stores media blobs temporarily, handles chunked background uploads, and updates payload references automatically.
* **Dispatch Routing**: Supports running deliveries via the standard **Job Queue** or instant background **Task Scheduler** workers.
* **Automatic Template Sync**: Downloads configured, approved multilingual templates directly from Meta's backend down to your Business Central database with a single action.
* **Failsafe Tracking**: Implements automatic exponential backoff retry policies, lock-prevention claiming, and operational logging.

---

## 2) Integration Guide

To consume this engine, add a dependency pointing to this App's `app.json` properties in your implementing project's `app.json` file. All public integration surfaces are exposed via **`codeunit 51100 "WhatsApp Mgmt"`**.

Below are the key scenarios and patterns for utilizing the base app engine.

### Scenario A: Sending a Text-Only Message via the Queue (Recommended)

Insert a message into the queue to let the platform handle the async dispatching, scheduling, and error-retry mechanics.

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    ComponentsJson: Text;
    IsSuccessful: Boolean;
begin
    // Structure of Meta parameter arrays formatted into JSON
    ComponentsJson := '[{"type":"body","parameters":[{"type":"text","text":"John Doe"},{"type":"text","text":"June 15, 2026"}]}]';

    IsSuccessful := WAMgmt.QueueTemplateMessage(
        '25261234567',                      // Recipient Phone No (Country Code + Number, no +)
        'your_approved_template_name',      // Meta Template Name
        'en',                               // Language Code
        ComponentsJson,                     // Body parameters JSON
        'INV-102501',                       // Reference No.
        'Sales Invoice',                    // Reference Description/Type
        Database::"Sales Invoice Header"    // Origin Table ID
    );
end;
```

---

### Scenario B: Sending a Message with an Attachment (PDF, Image, PNG)

When your template requires a header attachment (like a printed Invoice PDF or Receipt PNG), stage your attachment stream first. The base app will automatically handle uploading the file to Meta, swapping the placeholder token, and preparing the queue.

* **Step 1**: Stage your PDF/Document in-memory stream using `TryStageMedia`. This returns a randomized unique token placeholder and a staging `RecordId`.
* **Step 2**: Insert the returned placeholder token inside your template components JSON array.
* **Step 3**: Queue the message with `WithMedia = true`, supplying both the components payload and the staging record locator.

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    TempBlob: Codeunit "Temp Blob";
    PdfOutStream: OutStream;
    PdfInStream: InStream;
    PlaceholderToken: Text;
    StagedMediaRecId: RecordId;
    UploadErrorText: Text;
    ComponentsJson: Text;
    IsQueued: Boolean;
begin
    // 1. Generate or load your file/report bytes into a Temp Blob
    TempBlob.CreateOutStream(PdfOutStream);
    // [Fill stream with Report.SaveAs(Report::"...", ReportFormat::Pdf, OutStream) or custom code]
    TempBlob.CreateInStream(PdfInStream);

    // 2. Stage the stream - this obtains a random safety token and saves the blob
    if not WAMgmt.TryStageMedia(
        PlaceholderToken, 
        PdfInStream, 
        'INV-102501', 
        'pdf', 
        StagedMediaRecId, 
        UploadErrorText
    ) then 
        Error('Staging failed: %1', UploadErrorText);

    // 3. Construct your JSON. Notice we assign our returned `PlaceholderToken` to the document ID.
    // The Base App engine will automatically detect and replace this token with the actual Meta ID pre-delivery!
    ComponentsJson := 
      '[{"type":"header","parameters":[{"type":"document","document":{"id":"' + PlaceholderToken + '","filename":"Invoice_INV-102501.pdf"}}]},' +
      '{"type":"body","parameters":[{"type":"text","text":"John Doe"}]}]';

    // 4. Queue the message targeting the staged locator
    IsQueued := WAMgmt.QueueTemplateMessage(
        '25261234567',
        'document_invoice_template',
        'en',
        ComponentsJson,
        'INV-102501',
        'Sales Invoice',
        Database::"Sales Invoice Header",
        true,                // Set withMedia to true
        StagedMediaRecId     // Connect the staged media reference
    );
end;
```

---

### Scenario C: Direct Send (Bypassing the Queue entirely)

Use this scenario if you need to dispatch a message instantly, sync-blocked on the current session, without queueing it. This is useful for high-priority notifications (e.g., OTP codes post-validation) where you want to handle failures immediately in the UI.

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    ComponentsJson: Text;
    IsSuccessful: Boolean;
    StatusResponse: Text;
    WAId: Text;
begin
    ComponentsJson := '[{"type":"body","parameters":[{"type":"text","text":"Jane Doe"}]}]';
    
    // Sends directly to the Meta API without putting it into the queue
    IsSuccessful := WAMgmt.SendTemplateMessageIndividual(
        '25261234567',
        'welcome_template',
        'en',
        ComponentsJson,
        StatusResponse,
        WAId
    );
    
    if not IsSuccessful then
        Message('Direct send failed. API Response: %1', StatusResponse);
end;
```

---

### Scenario D: Direct Media Upload

If your application needs to upload files directly to Meta's servers (for example, caching media ahead of time or building dynamic message combinations) without using the queue staging pipeline.

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    TempBlob: Codeunit "Temp Blob";
    FileInStream: InStream;
    MediaId: Text;
    ErrorText: Text;
    IsUploaded: Boolean;
begin
    // Load your stream bytes into FileInStream
    TempBlob.CreateInStream(FileInStream);

    IsUploaded := WAMgmt.TryUploadFile(
        FileInStream, 
        'png', 
        'REF-001', 
        MediaId, 
        ErrorText
    );
    
    if IsUploaded then
        Message('Successfully uploaded to Meta. Media ID: %1', MediaId)
    else
        Message('Media upload failed: %1', ErrorText);
end;
```

---

### Scenario E: Synchronization of Multilingual Templates

Allows developers or system administrators to pull down the registered template configurations from your Meta Business account. Doing this provides real-time access to available templates directly inside Business Central.

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
begin
    if WAMgmt.SyncTemplates() then
        Message('Template catalogs synchronized successfully.')
    else
        Error('Failed to synchronize templates from Meta. Check your API Credentials.');
end;
```

---

## 3) Core DB Table & Page Directory

These pages and tables are provided by the utility app to facilitate setup, operations, and troubleshooting:

* **WhatsApp Setup** (`Page 51100` / `Table 51100`): Configure API Keys, Credentials, Phone IDs, and default Dispatching modes.
* **WhatsApp Message Queue** (`Page 51102` / `Table 51101`): Operational console to monitor, reset, or retry outgoing traffic statuses (`Pending`, `Incomplete`, `Processing`, `Sent`, `Failed`, `On Hold`).
* **WhatsApp Logs** (`Page 51103` / `Table 51102`): Comprehensive telemetry containing connection failures, validation exceptions, and API response errors.
* **WhatsApp Templates** (`Page 51101` / `Table 51103`): Repository of synchronized template definitions downloaded from your Meta Developer profile.
* **Wa Staging Media List** (`Page 51105` / `Table 51105`): Admin console to inspect raw staged files, verify placeholder replacements, or perform manual media uploads.

---

## 4) Setup & Platform Provisioning

When installing this utility on a fresh environment:

1. Open **WhatsApp Setup**.
2. Populate the parameters:
   * **API URL**: e.g., `https://graph.facebook.com`
   * **API Version**: e.g., `v18.0`
   * **Phone Number ID** / **WhatsApp Business ID** / **API Key**: Acquired from your Meta Developer Account console.
3. Configure the **Dispatch Method**:
   * `Job Queue` (Recommended): Leverages background execution entries.
   * `Task Scheduler`: Immediate delivery per item, running inside temporary developer task processes.
4. **Sync Templates**: Run the `Sync Templates` action to initialize metadata schemas.

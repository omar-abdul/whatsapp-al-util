# WhatsApp Util (Base App) for Business Central

Reusable AL utility app for WhatsApp integration in Microsoft Dynamics 365 Business Central.

This app is intended as a **platform layer**:
- queue + retry orchestration
- template send abstraction
- media upload + staged media replacement
- operational pages for setup/monitoring

Business-specific rules (which document, which template, who receives, report IDs, etc.) should live in a separate implementation app.

---

## 1) What this app provides

### Core capabilities
- Queue template messages into `WhatsApp Message Queue`
- Send through Meta Graph API (template messages)
- Retry with backoff and error tracking
- Two dispatch modes:
  - **Job Queue** (recommended for scale)
  - **Task Scheduler**
- Stage media in `Wa Media Staging` and replace placeholder in queue payload after upload
- Sync WhatsApp templates from API
- Download uploaded media by media id
- Log operational events in `WhatsApp Log`

### Main integration surface
- `codeunit 51100 "WhatsApp Mgmt"`

---

## 2) Object map

## Codeunits
- `51100 WhatsApp Mgmt` – public APIs used by other extensions
- `51101 WA Dispatcher` – batch dispatcher / scheduling helpers
- `51102 Logger` – writes `WhatsApp Log`
- `51103 WhatsApp Service` – HTTP/API layer
- `51104 Send Taskscheduler` – single-record send worker
- `51105 Send Taskscheduler Err` – scheduler error callback
- `51106 Installation Event` – install bootstrap + recurring jobs
- `51107 Media Cleanup` – retention cleanup
- `51108 Upload Staged Media Task` – upload staged media + payload replacement
- `51109 Upload Staged Media Task Err` – staged upload error callback
- `51110 WA Setup Validator` – setup preflight checks before API calls
- `51111 WA Queue State Mgt` – queue state transitions and retry/backoff policy
- `51112 WA Queue Processor` – shared single-message processing used by dispatchers
- `51113 WA Media Mgt` – staged media payload replacement and readiness checks

## Tables
- `51100 WhatsApp Setup`
- `51101 WhatsApp Message Queue`
- `51102 WhatsApp Log`
- `51103 WhatsApp Templates`
- `51104 Wa Media`
- `51105 Wa Media Staging`

## Pages
- `51100 WhatsApp Setup`
- `51101 WhatsApp Templates`
- `51102 WhatsApp Message Queue`
- `51103 WhatsApp Logs`
- `51104 Wa Media`
- `51105 Wa Staging Media List`

## Permission set
- `51100 Wa Admin`

---

## 3) Setup

Open **WhatsApp Setup** and configure:
- API URL
- API Version
- Phone Number ID
- WhatsApp Business ID
- API Key
- Dispatch Method (`Job Queue` or `Task Scheduler`)
- Retry Attempts

### Install behavior
On install per company:
- Ensures recurring **Media Cleanup** job queue exists
- Ensures/updates **WA Dispatcher** job queue according to dispatch mode

---

## 4) Dispatch model

### Job Queue mode (recommended)
- Messages are processed in batches by `WA Dispatcher`
- Better for high throughput / bulk posting scenarios

### Task Scheduler mode
- Messages are scheduled as tasks (single-record worker)
- Useful for smaller workloads or explicit scheduling behavior

---

## 5) Public API usage (`WhatsApp Mgmt`)

## 5.1 Queue message (no media)

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    ComponentsJson: Text;
    Ok: Boolean;
begin
    ComponentsJson := '[{"type":"body","parameters":[{"type":"text","text":"John"}]}]';

    Ok := WAMgmt.QueueTemplateMessage(
        '2526XXXXXXX',
        'payment_receipt_v1',
        'en',
        ComponentsJson,
        'INV-1001',
        'Cust. Ledger Entry',
        Database::"Cust. Ledger Entry");
end;
```

## 5.2 Stage media and queue message (with media)

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    TempBlob: Codeunit "Temp Blob";
    OutStr: OutStream;
    InStr: InStream;
    Placeholder: Text;
    StagingRecId: RecordId;
    ComponentsJson: Text;
    Ok: Boolean;
begin
    // prepare file stream
    TempBlob.CreateOutStream(OutStr);
    OutStr.WriteText('pdf bytes here');
    TempBlob.CreateInStream(InStr);

    // stage file and get placeholder token
    StagingRecId := WAMgmt.StageMedia(Placeholder, InStr, 'INV-1001', 'pdf');

    // include placeholder in template header component id
    ComponentsJson :=
      '[{"type":"header","parameters":[{"type":"document","document":{"id":"' + Placeholder + '","filename":"INV-1001.pdf"}}]},' +
      '{"type":"body","parameters":[{"type":"text","text":"John"}]}]';

    Ok := WAMgmt.QueueTemplateMessage(
        '2526XXXXXXX',
        'order_inv_v2',
        'en',
        ComponentsJson,
        'INV-1001',
        'Cust. Ledger Entry',
        Database::"Cust. Ledger Entry",
        true,
        StagingRecId);
end;
```

## 5.3 Direct send (bypass queue)

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    StatusResponse: Text;
    WAId: Text;
    Ok: Boolean;
    ComponentsJson: Text;
begin
    ComponentsJson := '[{"type":"body","parameters":[{"type":"text","text":"Jane"}]}]';
    Ok := WAMgmt.SendTemplateMessageIndividual('2526XXXXXXX', 'welcome_template', 'en', ComponentsJson, StatusResponse, WAId);
end;
```

## 5.4 Upload media directly

```al
var
    WAMgmt: Codeunit "WhatsApp Mgmt";
    TempBlob: Codeunit "Temp Blob";
    OutStr: OutStream;
    InStr: InStream;
    MediaId: Text;
    ErrorText: Text;
    Ok: Boolean;
begin
    TempBlob.CreateOutStream(OutStr);
    OutStr.WriteText('sample');
    TempBlob.CreateInStream(InStr);

    Ok := WAMgmt.TryUploadFile(InStr, 'txt', 'REF-1', MediaId, ErrorText);
end;
```

---

## 6) Media staging flow (important)

1. Integration app creates staged record using `StageMedia(...)` and gets placeholder.
2. Integration app inserts queue message with `WithMedia = true` and staged record id.
3. `Upload Staged Media Task` uploads staged blob, then replaces placeholder in queue components.
4. After replacement succeeds and all staged records for queue entry complete, queue message moves to `Pending`.
5. Dispatcher/scheduler sends message.

### Guardrails currently implemented
- Placeholder must exist in payload before replacement.
- Payload must change after replacement.
- Placeholder must not remain after replacement.
- Media id must exist in payload after replacement.

If validation fails, staging and queue are marked failed with error details.

---

## 7) Queue lifecycle (summary)

`Message Status Type` values include:
- `Pending`
- `Processing`
- `Incomplete`
- `Sent`
- `Delivered`
- `On Hold`
- `Failed`

Operational fields include retry/attempt counters, timestamps, processing worker id, schedule metadata, and error message.

---

## 8) Operational pages

- **WhatsApp Message Queue**: inspect statuses, reset/retry operations
- **WhatsApp Templates**: sync templates from API
- **Wa Media**: media records and download action
- **Wa Staging Media List**: inspect staged records and manual upload action
- **WhatsApp Logs**: troubleshooting trail

---

## 9) Security and permissions

- This app includes permission set: `Wa Admin`
- Pages use `AccessByPermission` based on tabledata read rights.
- Assign `Wa Admin` only to authorized operations/admin users.
- For broader deployment, consider adding `Wa Operator` and `Wa Viewer` role sets.

---

## 10) Integration guidance for dependent apps

Keep dependent app responsibilities:
- document/event detection
- template mapping by business rules
- recipient collection/normalization
- report generation (if needed)
- calling `WhatsApp Mgmt` APIs

Keep Base App responsibilities:
- API transport
- queue orchestration
- retries/dispatch
- media staging/upload
- operational logging

---

## 11) Known constraints / notes

- Public signatures use `Recipient` spelling.
- Queue methods return `Boolean`; log/error fields should be inspected for operational diagnosis.
- Prefer queue-based integration in production over direct send.

---

## 12) CI/CD – taking this to the next level

To move from manual deployment to production-grade CI/CD:

### A. Repo and branching
- Use trunk-based or GitFlow with protected `main`
- Require PR review + passing pipeline checks
- Versioning strategy (semantic, e.g. `1.0.0.x`)

### B. Build pipeline (automated)
For each PR/commit:
1. Restore symbols/dependencies
2. Compile AL app (`alc`)
3. Run CodeCop/AppSourceCop/PerTenantExtensionCop as required
4. Fail on warnings promoted to errors for critical rules
5. Produce signed `.app` artifact

### C. Test pipeline
- Add separate AL **test app** depending on this Base App
- Run automated tests in container/sandbox (BcContainerHelper or SaaS pipeline agent)
- Minimum suites:
  - queue insert state
  - retry state transitions
  - staging-to-payload replacement path
  - dispatcher claim/release behavior

### D. Environment promotion
- Dev -> Test/UAT -> Prod promotion gates
- Publish/install via scripts (PowerShell/Azure DevOps/GitHub Actions)
- No direct manual prod publish except break-glass

### E. Release quality gates
- changelog generated from PR labels/commits
- upgrade test from previous app versions
- smoke tests post-deploy:
  - setup load
  - queue insert
  - staged media upload
  - template sync

### F. Secrets and configuration
- Store API key in secure secret store (not repo)
- Use environment variable groups/key vault for pipeline secrets
- Avoid hardcoded tenant/company specific config in source

### G. Observability
- Structured log policy and retention
- Alerting thresholds (failed queue count, stale processing count)
- Operational runbook for retry/reset/stuck records

### H. App governance
- Fill `app.json` metadata for distributable quality:
  - `brief`, `privacyStatement`, `EULA`, `help`, `logo`
- Consider reducing `resourceExposurePolicy` for production builds

---

## 13) Suggested next improvements

1. Add `Wa Operator` and `Wa Viewer` permission sets.
2. Add automated tests (test app) and CI pipeline enforcement.
3. Add retention/cleanup for queue/log/staging tables (configurable).
4. Add correlation ids across queue/log/staging for faster incident tracing.
5. Add webhook/status callback handling if delivery lifecycle tracking is required.

---

If you are integrating from an implementation app, start with `WhatsApp Mgmt.QueueTemplateMessage(...)` and keep business-specific rules outside this Base App.

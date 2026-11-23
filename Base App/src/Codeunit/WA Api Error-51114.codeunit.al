namespace SarinAnalytics;

codeunit 51114 "WA Api Error"
{
    internal procedure FormatSendFailure(ResponseBody: Text; HttpStatusCode: Integer; ReasonPhrase: Text): Text
    var
        GraphError: Text;
        HttpSuffix: Text;
    begin
        HttpSuffix := ' HTTP ' + Format(HttpStatusCode);
        if ReasonPhrase <> '' then
            HttpSuffix += ' ' + ReasonPhrase;

        if TryFormatGraphError(ResponseBody, GraphError) then
            exit(GraphError + HttpSuffix);

        if ResponseBody = '' then
            exit('WhatsApp API call failed.' + HttpSuffix);

        exit(ResponseBody + HttpSuffix);
    end;

    internal procedure TryFormatGraphError(ResponseBody: Text; var ErrorText: Text): Boolean
    var
        Root: JsonObject;
        ErrorTok: JsonToken;
        ErrorObj: JsonObject;
        ValueTok: JsonToken;
        DataTok: JsonToken;
        CodeText: Text;
        MessageText: Text;
        DetailsText: Text;
        TraceText: Text;
    begin
        Clear(ErrorText);
        if not Root.ReadFrom(ResponseBody) then
            exit(false);
        if not Root.Get('error', ErrorTok) or not ErrorTok.IsObject() then
            exit(false);

        ErrorObj := ErrorTok.AsObject();
        if ErrorObj.Get('code', ValueTok) and ValueTok.IsValue() then
            CodeText := ValueTok.AsValue().AsText();
        if ErrorObj.Get('message', ValueTok) and ValueTok.IsValue() then
            MessageText := ValueTok.AsValue().AsText();
        if ErrorObj.Get('error_data', DataTok) and DataTok.IsObject() then
            if DataTok.AsObject().Get('details', ValueTok) and ValueTok.IsValue() then
                DetailsText := ValueTok.AsValue().AsText();
        if ErrorObj.Get('fbtrace_id', ValueTok) and ValueTok.IsValue() then
            TraceText := ValueTok.AsValue().AsText();

        if (CodeText = '') and (MessageText = '') and (DetailsText = '') then
            exit(false);

        ErrorText := 'WhatsApp API error';
        if CodeText <> '' then
            ErrorText += ' ' + CodeText;
        ErrorText += ':';
        if MessageText <> '' then
            ErrorText += ' ' + MessageText;
        if DetailsText <> '' then
            ErrorText += ' ' + DetailsText;
        if TraceText <> '' then
            ErrorText += ' Trace ' + TraceText + '.';
        exit(true);
    end;

    internal procedure HealthStatusBlocksSending(HealthBody: Text; var BlockReason: Text): Boolean
    var
        Root: JsonObject;
        HealthTok: JsonToken;
        HealthObj: JsonObject;
        StatusTok: JsonToken;
        EntitiesTok: JsonToken;
        EntityTok: JsonToken;
        Reason: TextBuilder;
    begin
        Clear(BlockReason);
        if not Root.ReadFrom(HealthBody) then
            exit(false);
        if not Root.Get('health_status', HealthTok) or not HealthTok.IsObject() then
            exit(false);

        HealthObj := HealthTok.AsObject();
        if not HealthObj.Get('can_send_message', StatusTok) or not StatusTok.IsValue() then
            exit(false);
        if StatusTok.AsValue().AsText() <> 'BLOCKED' then
            exit(false);

        Reason.Append('WhatsApp cannot send messages (BLOCKED).');
        if HealthObj.Get('entities', EntitiesTok) and EntitiesTok.IsArray() then
            foreach EntityTok in EntitiesTok.AsArray() do
                if EntityTok.IsObject() then
                    AppendBlockedEntity(EntityTok.AsObject(), Reason);

        BlockReason := Reason.ToText();
        exit(true);
    end;

    internal procedure IsNonRetryableFailure(ErrorText: Text): Boolean
    begin
        exit(
            (StrPos(ErrorText, '131042') > 0) or
            (StrPos(ErrorText, '2388103') > 0) or
            (StrPos(ErrorText, '141006') > 0) or
            (StrPos(ErrorText, 'cannot send messages (BLOCKED)') > 0));
    end;

    local procedure AppendBlockedEntity(EntityObj: JsonObject; var Reason: TextBuilder)
    var
        ValueTok: JsonToken;
        ErrorsTok: JsonToken;
        ErrorTok: JsonToken;
        ErrorObj: JsonObject;
        EntityType: Text;
        EntityId: Text;
    begin
        if not EntityObj.Get('can_send_message', ValueTok) or not ValueTok.IsValue() then
            exit;
        if ValueTok.AsValue().AsText() <> 'BLOCKED' then
            exit;

        EntityType := 'node';
        if EntityObj.Get('entity_type', ValueTok) and ValueTok.IsValue() then
            EntityType := ValueTok.AsValue().AsText();
        EntityId := '';
        if EntityObj.Get('id', ValueTok) and ValueTok.IsValue() then
            EntityId := ValueTok.AsValue().AsText();

        Reason.Append(' ');
        Reason.Append(EntityType);
        if EntityId <> '' then begin
            Reason.Append(' ');
            Reason.Append(EntityId);
        end;
        Reason.Append(':');

        if not EntityObj.Get('errors', ErrorsTok) or not ErrorsTok.IsArray() then
            exit;

        foreach ErrorTok in ErrorsTok.AsArray() do
            if ErrorTok.IsObject() then begin
                ErrorObj := ErrorTok.AsObject();
                if ErrorObj.Get('error_code', ValueTok) and ValueTok.IsValue() then begin
                    Reason.Append(' error ');
                    Reason.Append(ValueTok.AsValue().AsText());
                    Reason.Append('.');
                end;
                if ErrorObj.Get('error_description', ValueTok) and ValueTok.IsValue() then begin
                    Reason.Append(' ');
                    Reason.Append(ValueTok.AsValue().AsText());
                end;
                if ErrorObj.Get('possible_solution', ValueTok) and ValueTok.IsValue() then begin
                    Reason.Append(' ');
                    Reason.Append(ValueTok.AsValue().AsText());
                end;
            end;
    end;
}

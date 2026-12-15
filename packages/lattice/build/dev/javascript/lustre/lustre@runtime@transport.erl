-module(lustre@runtime@transport).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([mount/8, reconcile/2, emit/2, provide/2, subscribe/1, unsubscribe/1, attribute_changed/2, event_fired/3, property_changed/2, batch/1, context_provided/2, client_message_to_json/1, context_provided_decoder/0, server_message_decoder/0]).
-export_type([client_message/1, server_message/0]).
-moduledoc(false).

-type client_message(JNB) :: {mount, integer(), boolean(), boolean(), list(binary()), list(binary()), list(binary()), gleam@dict:dict(binary(), gleam@json:json()), lustre@vdom@vnode:element(JNB), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JNB)), lustre@vdom@vnode:element(JNB))} | {reconcile, integer(), lustre@vdom@patch:patch(JNB), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JNB)), lustre@vdom@vnode:element(JNB))} | {emit, integer(), binary(), gleam@json:json()} | {provide, integer(), binary(), gleam@json:json()} | {subscribe, integer(), binary()} | {unsubscribe, integer(), binary()}.

-type server_message() :: {batch, integer(), list(server_message())} | {attribute_changed, integer(), binary(), binary()} | {property_changed, integer(), binary(), gleam@dynamic:dynamic_()} | {event_fired, integer(), binary(), binary(), gleam@dynamic:dynamic_()} | {context_provided, integer(), binary(), gleam@dynamic:dynamic_()}.

-spec mount(boolean(), boolean(), list(binary()), list(binary()), list(binary()), gleam@dict:dict(binary(), gleam@json:json()), lustre@vdom@vnode:element(JNH), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JNH)), lustre@vdom@vnode:element(JNH))) -> client_message(JNH).
-doc(false).
mount(Open_shadow_root, Will_adopt_styles, Observed_attributes, Observed_properties, Requested_contexts, Provided_contexts, Vdom, Memos) ->
    {mount, 0, Open_shadow_root, Will_adopt_styles, Observed_attributes, Observed_properties, Requested_contexts, Provided_contexts, Vdom, Memos}.

-spec reconcile(lustre@vdom@patch:patch(JNL), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JNL)), lustre@vdom@vnode:element(JNL))) -> client_message(JNL).
-doc(false).
reconcile(Patch, Memos) ->
    {reconcile, 1, Patch, Memos}.

-spec emit(binary(), gleam@json:json()) -> client_message(any()).
-doc(false).
emit(Name, Data) ->
    {emit, 2, Name, Data}.

-spec provide(binary(), gleam@json:json()) -> client_message(any()).
-doc(false).
provide(Key, Value) ->
    {provide, 3, Key, Value}.

-spec subscribe(binary()) -> client_message(any()).
-doc(false).
subscribe(Key) ->
    {subscribe, 4, Key}.

-spec unsubscribe(binary()) -> client_message(any()).
-doc(false).
unsubscribe(Key) ->
    {unsubscribe, 5, Key}.

-spec attribute_changed(binary(), binary()) -> server_message().
-doc(false).
attribute_changed(Name, Value) ->
    {attribute_changed, 0, Name, Value}.

-spec event_fired(binary(), binary(), gleam@dynamic:dynamic_()) -> server_message().
-doc(false).
event_fired(Path, Name, Event) ->
    {event_fired, 1, Path, Name, Event}.

-spec property_changed(binary(), gleam@dynamic:dynamic_()) -> server_message().
-doc(false).
property_changed(Name, Value) ->
    {property_changed, 2, Name, Value}.

-spec batch(list(server_message())) -> server_message().
-doc(false).
batch(Messages) ->
    {batch, 3, Messages}.

-spec context_provided(binary(), gleam@dynamic:dynamic_()) -> server_message().
-doc(false).
context_provided(Key, Value) ->
    {context_provided, 4, Key, Value}.

-spec unsubscribe_to_json(integer(), binary()) -> gleam@json:json().
-doc(false).
unsubscribe_to_json(Kind, Key) ->
    gleam@json:object([{~"kind", gleam@json:int(Kind)}, {~"key", gleam@json:string(Key)}]).

-spec subscribe_to_json(integer(), binary()) -> gleam@json:json().
-doc(false).
subscribe_to_json(Kind, Key) ->
    gleam@json:object([{~"kind", gleam@json:int(Kind)}, {~"key", gleam@json:string(Key)}]).

-spec provide_to_json(integer(), binary(), gleam@json:json()) -> gleam@json:json().
-doc(false).
provide_to_json(Kind, Key, Value) ->
    gleam@json:object([{~"kind", gleam@json:int(Kind)}, {~"key", gleam@json:string(Key)}, {~"value", Value}]).

-spec emit_to_json(integer(), binary(), gleam@json:json()) -> gleam@json:json().
-doc(false).
emit_to_json(Kind, Name, Data) ->
    gleam@json:object([{~"kind", gleam@json:int(Kind)}, {~"name", gleam@json:string(Name)}, {~"data", Data}]).

-spec reconcile_to_json(integer(), lustre@vdom@patch:patch(JOI), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JOI)), lustre@vdom@vnode:element(JOI))) -> gleam@json:json().
-doc(false).
reconcile_to_json(Kind, Patch, Memos) ->
    gleam@json:object([{~"kind", gleam@json:int(Kind)}, {~"patch", lustre@vdom@patch:to_json(Patch, Memos)}]).

-spec mount_to_json(integer(), boolean(), boolean(), list(binary()), list(binary()), list(binary()), gleam@dict:dict(binary(), gleam@json:json()), lustre@vdom@vnode:element(JOF), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JOF)), lustre@vdom@vnode:element(JOF))) -> gleam@json:json().
-doc(false).
mount_to_json(Kind, Open_shadow_root, Will_adopt_styles, Observed_attributes, Observed_properties, Requested_contexts, Provided_contexts, Vdom, Memos) ->
    gleam@json:object([{~"kind", gleam@json:int(Kind)}, {~"open_shadow_root", gleam@json:bool(Open_shadow_root)}, {~"will_adopt_styles", gleam@json:bool(Will_adopt_styles)}, {~"observed_attributes", gleam@json:array(Observed_attributes, fun gleam@json:string/1)}, {~"observed_properties", gleam@json:array(Observed_properties, fun gleam@json:string/1)}, {~"requested_contexts", gleam@json:array(Requested_contexts, fun gleam@json:string/1)}, {~"provided_contexts", gleam@json:dict(Provided_contexts, fun gleam@function:identity/1, fun gleam@function:identity/1)}, {~"vdom", lustre@vdom@vnode:to_json(Vdom, Memos)}]).

-spec client_message_to_json(client_message(any())) -> gleam@json:json().
-doc(false).
client_message_to_json(Message) ->
    case Message of
        {mount, Kind, Open_shadow_root, Will_adopt_styles, Observed_attributes, Observed_properties, Requested_contexts, Provided_contexts, Vdom, Memos} ->
            mount_to_json(Kind, Open_shadow_root, Will_adopt_styles, Observed_attributes, Observed_properties, Requested_contexts, Provided_contexts, Vdom, Memos);

        {reconcile, Kind@1, Patch, Memos@1} ->
            reconcile_to_json(Kind@1, Patch, Memos@1);

        {emit, Kind@2, Name, Data} ->
            emit_to_json(Kind@2, Name, Data);

        {provide, Kind@3, Key, Value} ->
            provide_to_json(Kind@3, Key, Value);

        {subscribe, Kind@4, Key@1} ->
            subscribe_to_json(Kind@4, Key@1);

        {unsubscribe, Kind@5, Key@2} ->
            unsubscribe_to_json(Kind@5, Key@2)
    end.

-spec context_provided_decoder() -> gleam@dynamic@decode:decoder(server_message()).
-doc(false).
context_provided_decoder() ->
    gleam@dynamic@decode:field(~"key", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Key) ->
        gleam@dynamic@decode:field(~"value", {decoder, fun gleam@dynamic@decode:decode_dynamic/1}, fun(Value) ->
            gleam@dynamic@decode:success(context_provided(Key, Value))
        end)
    end).

-spec event_fired_decoder() -> gleam@dynamic@decode:decoder(server_message()).
-doc(false).
event_fired_decoder() ->
    gleam@dynamic@decode:field(~"path", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Path) ->
        gleam@dynamic@decode:field(~"name", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Name) ->
            gleam@dynamic@decode:field(~"event", {decoder, fun gleam@dynamic@decode:decode_dynamic/1}, fun(Event) ->
                gleam@dynamic@decode:success(event_fired(Path, Name, Event))
            end)
        end)
    end).

-spec property_changed_decoder() -> gleam@dynamic@decode:decoder(server_message()).
-doc(false).
property_changed_decoder() ->
    gleam@dynamic@decode:field(~"name", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Name) ->
        gleam@dynamic@decode:field(~"value", {decoder, fun gleam@dynamic@decode:decode_dynamic/1}, fun(Value) ->
            gleam@dynamic@decode:success(property_changed(Name, Value))
        end)
    end).

-spec attribute_changed_decoder() -> gleam@dynamic@decode:decoder(server_message()).
-doc(false).
attribute_changed_decoder() ->
    gleam@dynamic@decode:field(~"name", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Name) ->
        gleam@dynamic@decode:field(~"value", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Value) ->
            gleam@dynamic@decode:success(attribute_changed(Name, Value))
        end)
    end).

-spec batch_decoder() -> gleam@dynamic@decode:decoder(server_message()).
-doc(false).
batch_decoder() ->
    gleam@dynamic@decode:field(~"messages", gleam@dynamic@decode:list(server_message_decoder()), fun(Messages) ->
        gleam@dynamic@decode:success(batch(Messages))
    end).

-spec server_message_decoder() -> gleam@dynamic@decode:decoder(server_message()).
-doc(false).
server_message_decoder() ->
    gleam@dynamic@decode:field(~"kind", {decoder, fun gleam@dynamic@decode:decode_int/1}, fun(Kind) ->
        case Kind of
            _ when Kind =:= 0 ->
                attribute_changed_decoder();

            _ when Kind =:= 2 ->
                property_changed_decoder();

            _ when Kind =:= 1 ->
                event_fired_decoder();

            _ when Kind =:= 3 ->
                batch_decoder();

            _ when Kind =:= 4 ->
                context_provided_decoder();

            _ ->
                gleam@dynamic@decode:failure(batch([]), ~"")
        end
    end).


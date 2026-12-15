-module(ogre@operation).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([get/1, post/1, set_query/2, set_header/3, set_body/2, to_request/2, prefix_path/2]).
-export_type([operation/1]).

-type operation(EQY) :: {operation, gleam@http:method(), binary(), gleam@option:option(binary()), list({binary(), binary()}), EQY}.

-file("src/ogre/operation.gleam", 21).
-spec default(gleam@http:method(), binary()) -> operation(bitstring()).
-doc(~" An operation with commonly used default values.
 This operation can be used as an initial value and then update to create the desired operation.").
default(Method, Path) ->
    {operation, Method, Path, none, [], <<>>}.

-file("src/ogre/operation.gleam", 26).
-spec get(binary()) -> operation(bitstring()).
-doc(~" Construct an operation to GET from the given path.").
get(Path) ->
    default(get, Path).

-file("src/ogre/operation.gleam", 31).
-spec post(binary()) -> operation(bitstring()).
-doc(~" Construct an operation to POST to the given path.").
post(Path) ->
    default(post, Path).

-file("src/ogre/operation.gleam", 38).
-spec set_query(operation(ERC), list({binary(), binary()})) -> operation(ERC).
-doc(~" Set the query of the request.
 Query params will be percent encoded before being added to the Request.
").
set_query(Operation, Query) ->
    Query@1 = begin
        _pipe = gleam@list:map(Query, fun(Pair) ->
            {Key, Value} = Pair,
            <<<<(gleam_stdlib:percent_encode(Key))/binary, "="/utf8>>/binary, (gleam_stdlib:percent_encode(Value))/binary>>
        end),
        _pipe@1 = gleam@string:join(_pipe, ~"&"),
        {some, _pipe@1}
    end,
    {operation, erlang:element(2, Operation), erlang:element(3, Operation), Query@1, erlang:element(5, Operation), erlang:element(6, Operation)}.

-file("src/ogre/operation.gleam", 60).
-spec set_header(operation(ERG), binary(), binary()) -> operation(ERG).
-doc(~" Set the header with the given value under the given header key.

 If already present, it is replaced.

 Header keys are always lowercase in `gleam_http`. To use any uppercase
 letter is invalid.
").
set_header(Operation, Key, Value) ->
    Headers = gleam@list:key_set(erlang:element(5, Operation), string:lowercase(Key), Value),
    {operation, erlang:element(2, Operation), erlang:element(3, Operation), erlang:element(4, Operation), Headers, erlang:element(6, Operation)}.

-file("src/ogre/operation.gleam", 70).
-spec set_body(operation(any()), ERL) -> operation(ERL).
-doc(~" Set the body of the request, overwriting any existing body.").
set_body(Req, Body) ->
    {operation, erlang:element(2, Req), erlang:element(3, Req), erlang:element(4, Req), erlang:element(5, Req), Body}.

-file("src/ogre/operation.gleam", 78).
-spec to_request(operation(ERN), ogre@origin:origin()) -> gleam@http@request:request(ERN).
-doc(~" Convert an operation to a request targeting the provided origin.").
to_request(Operation, Origin) ->
    {request, erlang:element(2, Operation), erlang:element(5, Operation), erlang:element(6, Operation), erlang:element(2, Origin), erlang:element(3, Origin), erlang:element(4, Origin), erlang:element(3, Operation), erlang:element(4, Operation)}.

-file("src/ogre/operation.gleam", 95).
-spec prefix_path(operation(ERQ), binary()) -> operation(ERQ).
-doc(~" Push a path prefix onto an operation").
prefix_path(Operation, Prefix) ->
    Path = <<Prefix/binary, (erlang:element(3, Operation))/binary>>,
    {operation, erlang:element(2, Operation), Path, erlang:element(4, Operation), erlang:element(5, Operation), erlang:element(6, Operation)}.


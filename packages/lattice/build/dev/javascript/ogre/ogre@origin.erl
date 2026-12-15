-module(ogre@origin).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([http/1, https/1, to_request/1, to_uri/1, from_uri/1, from_uri_strict/1, to_string/1, from_string/1, from_string_strict/1]).
-export_type([origin/0]).

-type origin() :: {origin, gleam@http:scheme(), binary(), gleam@option:option(integer())}.

-file("src/ogre/origin.gleam", 16).
-spec http(binary()) -> origin().
http(Host) ->
    {origin, http, Host, none}.

-file("src/ogre/origin.gleam", 12).
-spec https(binary()) -> origin().
https(Host) ->
    {origin, https, Host, none}.

-file("src/ogre/origin.gleam", 20).
-spec to_request(origin()) -> gleam@http@request:request(binary()).
to_request(Origin) ->
    {origin, Scheme, Host, Port} = Origin,
    Request = begin
        _pipe = gleam@http@request:new(),
        _pipe@1 = gleam@http@request:set_scheme(_pipe, Scheme),
        gleam@http@request:set_host(_pipe@1, Host)
    end,
    case Port of
        {some, Port@1} ->
            gleam@http@request:set_port(Request, Port@1);

        none ->
            Request
    end.

-file("src/ogre/origin.gleam", 32).
-spec to_uri(origin()) -> gleam@uri:uri().
to_uri(Origin) ->
    {origin, Scheme, Host, Port} = Origin,
    {uri, {some, gleam@http:scheme_to_string(Scheme)}, none, {some, Host}, Port, ~"", none, none}.

-file("src/ogre/origin.gleam", 45).
-spec from_uri(gleam@uri:uri()) -> {ok, origin()} | {error, nil}.
from_uri(Uri) ->
    case Uri of
        {uri, {some, Scheme}, _, {some, Host}, Port, _, _, _} ->
            case gleam@http:scheme_from_string(Scheme) of
                {ok, Scheme@1} ->
                    {ok, {origin, Scheme@1, Host, Port}};

                {error, nil} ->
                    {error, nil}
            end;

        _ ->
            {error, nil}
    end.

-file("src/ogre/origin.gleam", 60).
-spec from_uri_strict(gleam@uri:uri()) -> {ok, origin()} | {error, nil}.
-doc(~" Convert a url representing an origin into an `Origin` type.
 Will fail if the url has any additional components.
 
 use `from_url` to extract an origin from a url.").
from_uri_strict(Uri) ->
    case Uri of
        {uri, {some, Scheme}, none, {some, Host}, Port, ~"", none, none} ->
            case gleam@http:scheme_from_string(Scheme) of
                {ok, Scheme@1} ->
                    {ok, {origin, Scheme@1, Host, Port}};

                {error, nil} ->
                    {error, nil}
            end;

        _ ->
            {error, nil}
    end.

-file("src/ogre/origin.gleam", 79).
-spec to_string(origin()) -> binary().
to_string(Origin) ->
    {origin, Scheme, Host, Port} = Origin,
    Scheme@1 = gleam@http:scheme_to_string(Scheme),
    Port@1 = case Port of
        none ->
            ~"";

        {some, Port@2} ->
            <<":"/utf8, (erlang:integer_to_binary(Port@2))/binary>>
    end,
    <<<<<<Scheme@1/binary, "://"/utf8>>/binary, Host/binary>>/binary, Port@1/binary>>.

-file("src/ogre/origin.gleam", 89).
-spec from_string(binary()) -> {ok, origin()} | {error, nil}.
from_string(Uri) ->
    gleam@result:'try'(gleam_stdlib:uri_parse(Uri), fun(Uri@1) ->
        from_uri(Uri@1)
    end).

-file("src/ogre/origin.gleam", 98).
-spec from_string_strict(binary()) -> {ok, origin()} | {error, nil}.
-doc(~" Parse an `Origin` from a string.
 Will fail if the string contains a path, query or hash component.
 
 use `from_string` for loose requirements to extract an origin from any valid url string.").
from_string_strict(Uri) ->
    gleam@result:'try'(gleam_stdlib:uri_parse(Uri), fun(Uri@1) ->
        from_uri_strict(Uri@1)
    end).


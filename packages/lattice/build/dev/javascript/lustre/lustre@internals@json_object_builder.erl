-module(lustre@internals@json_object_builder).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([new/0, json/3, tagged/1, build/1, string/3, int/3, bool/3, list/4, object/3]).
-moduledoc(false).

-spec new() -> list({binary(), gleam@json:json()}).
-doc(false).
new() ->
    [].

-spec json(list({binary(), gleam@json:json()}), binary(), gleam@json:json()) -> list({binary(), gleam@json:json()}).
-doc(false).
json(Entries, Key, Value) ->
    [{Key, Value} | Entries].

-spec tagged(integer()) -> list({binary(), gleam@json:json()}).
-doc(false).
tagged(Kind) ->
    [{~"kind", gleam@json:int(Kind)}].

-spec build(list({binary(), gleam@json:json()})) -> gleam@json:json().
-doc(false).
build(Entries) ->
    gleam@json:object(Entries).

-spec string(list({binary(), gleam@json:json()}), binary(), binary()) -> list({binary(), gleam@json:json()}).
-doc(false).
string(Entries, Key, Value) ->
    case Value /= ~"" of
        true ->
            [{Key, gleam@json:string(Value)} | Entries];

        false ->
            Entries
    end.

-spec int(list({binary(), gleam@json:json()}), binary(), integer()) -> list({binary(), gleam@json:json()}).
-doc(false).
int(Entries, Key, Value) ->
    case Value /= 0 of
        true ->
            [{Key, gleam@json:int(Value)} | Entries];

        false ->
            Entries
    end.

-spec bool(list({binary(), gleam@json:json()}), binary(), boolean()) -> list({binary(), gleam@json:json()}).
-doc(false).
bool(Entries, Key, Value) ->
    case Value of
        true ->
            [{Key, gleam@json:int(1)} | Entries];

        false ->
            Entries
    end.

-spec list(list({binary(), gleam@json:json()}), binary(), list(FII), fun((FII) -> gleam@json:json())) -> list({binary(), gleam@json:json()}).
-doc(false).
list(Entries, Key, Values, To_json) ->
    case Values of
        [] ->
            Entries;

        _ ->
            [{Key, gleam@json:array(Values, To_json)} | Entries]
    end.

-spec object(list({binary(), gleam@json:json()}), binary(), list({binary(), gleam@json:json()})) -> list({binary(), gleam@json:json()}).
-doc(false).
object(Entries, Key, Nested) ->
    case Nested of
        [] ->
            Entries;

        _ ->
            [{Key, gleam@json:object(Nested)} | Entries]
    end.


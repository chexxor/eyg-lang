-module(lustre@internals@mutable_map).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([new/0, unsafe_get/2, get_or_compute/3, has_key/2, insert/3, delete/2, size/1, is_empty/1]).
-export_type([mutable_map/2]).
-moduledoc(false).

-type mutable_map(HKI, HKJ) :: any() | {gleam_phantom, HKI, HKJ}.

-spec new() -> mutable_map(any(), any()).
-doc(false).
new() ->
    maps:new().

-spec unsafe_get(mutable_map(HKO, HKP), HKO) -> HKP.
-doc(false).
unsafe_get(Map, Key) ->
    maps:get(Key, Map).

-spec get_or_compute(mutable_map(HKW, HKX), HKW, fun(() -> HKX)) -> HKX.
-doc(false).
get_or_compute(Map, Key, Compute) ->
    case gleam@dict:get(Map, Key) of
        {ok, Value} ->
            Value;

        _ ->
            Compute()
    end.

-spec has_key(mutable_map(HLG, any()), HLG) -> boolean().
-doc(false).
has_key(Map, Key) ->
    maps:is_key(Key, Map).

-spec insert(mutable_map(HLO, HLP), HLO, HLP) -> mutable_map(HLO, HLP).
-doc(false).
insert(Map, Key, Value) ->
    maps:put(Key, Value, Map).

-spec delete(mutable_map(HMA, HMB), HMA) -> mutable_map(HMA, HMB).
-doc(false).
delete(Map, Key) ->
    maps:remove(Key, Map).

-spec size(mutable_map(any(), any())) -> integer().
-doc(false).
size(Map) ->
    maps:size(Map).

-spec is_empty(mutable_map(any(), any())) -> boolean().
-doc(false).
is_empty(Map) ->
    maps:size(Map) =:= 0.


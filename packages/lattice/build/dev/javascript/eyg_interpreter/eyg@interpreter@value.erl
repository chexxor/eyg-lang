-module(eyg@interpreter@value).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([unit/0, tag/1, true/0, false/0, bool/1, ok/1, error/1, some/1, none/0, option/2]).
-export_type([value/2, switch/1]).

-type value(JSV, JSW) :: {binary, bitstring()} | {integer, integer()} | {string, binary()} | {linked_list, list(value(JSV, JSW))} | {record, gleam@dict:dict(binary(), value(JSV, JSW))} | {tagged, binary(), value(JSV, JSW)} | {closure, binary(), {eyg@ir@tree:expression(JSV), JSV}, list({binary(), value(JSV, JSW)})} | {partial, switch(JSW), list(value(JSV, JSW))}.

-type switch(JSX) :: cons | {extend, binary()} | {overwrite, binary()} | {select, binary()} | {tag, binary()} | {match, binary()} | no_cases | {perform, binary()} | {handle, binary()} | {resume, JSX} | {builtin, binary()}.

-spec unit() -> value(any(), any()).
unit() ->
    {record, maps:new()}.

-spec tag(binary()) -> value(any(), any()).
tag(Label) ->
    {partial, {tag, Label}, []}.

-spec true() -> value(any(), any()).
true() ->
    {tagged, ~"True", unit()}.

-spec false() -> value(any(), any()).
false() ->
    {tagged, ~"False", unit()}.

-spec bool(boolean()) -> value(any(), any()).
bool(In) ->
    case In of
        true ->
            true();

        false ->
            false()
    end.

-spec ok(value(JVB, JVC)) -> value(JVB, JVC).
ok(Value) ->
    {tagged, ~"Ok", Value}.

-spec error(value(JVD, JVE)) -> value(JVD, JVE).
error(Reason) ->
    {tagged, ~"Error", Reason}.

-spec some(value(JVF, JVG)) -> value(JVF, JVG).
some(Value) ->
    {tagged, ~"Some", Value}.

-spec none() -> value(any(), any()).
none() ->
    {tagged, ~"None", unit()}.

-spec option(gleam@option:option(JVR), fun((JVR) -> value(JVS, JVT))) -> value(JVS, JVT).
option(Option, Cast) ->
    case Option of
        {some, Value} ->
            some(Cast(Value));

        none ->
            none()
    end.


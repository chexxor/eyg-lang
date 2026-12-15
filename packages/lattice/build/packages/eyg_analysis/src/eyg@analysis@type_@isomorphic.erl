-module(eyg@analysis@type_@isomorphic).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([do_rows/2, rows/1, record/1, union/1, result/2, option/1, key_value_list/1, reference/0, ast/0]).
-export_type([type/1]).

-type type(JSV) :: {var, JSV} | {'fun', type(JSV), type(JSV), type(JSV)} | binary | integer | string | {list, type(JSV)} | {record, type(JSV)} | {union, type(JSV)} | empty | {row_extend, binary(), type(JSV), type(JSV)} | {effect_extend, binary(), {type(JSV), type(JSV)}, type(JSV)} | never | {promise, type(JSV)}.

-spec do_rows(list({binary(), type(JUH)}), type(JUH)) -> type(JUH).
do_rows(Rows, Tail) ->
    gleam@list:fold(lists:reverse(Rows), Tail, fun(Tail@1, Row) ->
        {Label, Value} = Row,
        {row_extend, Label, Value, Tail@1}
    end).

-spec rows(list({binary(), type(JUJ)})) -> type(JUJ).
rows(Rows) ->
    do_rows(Rows, empty).

-spec record(list({binary(), type(JUL)})) -> type(JUL).
record(Fields) ->
    {record, rows(Fields)}.

-spec union(list({binary(), type(JUN)})) -> type(JUN).
union(Fields) ->
    {union, rows(Fields)}.

-spec result(type(JUR), type(JUR)) -> type(JUR).
result(Value, Reason) ->
    {union, {row_extend, ~"Ok", Value, {row_extend, ~"Error", Reason, empty}}}.

-spec option(type(JUY)) -> type(JUY).
option(Value) ->
    {union, {row_extend, ~"Some", Value, {row_extend, ~"None", {record, empty}, empty}}}.

-spec key_value_list(type(JVC)) -> type(JVC).
key_value_list(Inner) ->
    {list, record([{~"key", string}, {~"value", Inner}])}.

-spec reference() -> type(any()).
reference() ->
    union([{~"Content", string}, {~"Package", string}, {~"Version", record([{~"package", string}, {~"version", integer}])}, {~"Pinned", record([{~"package", string}, {~"version", integer}, {~"cid", string}])}, {~"Relative", string}]).

-spec ast() -> type(any()).
ast() ->
    {list, union([{~"Variable", string}, {~"Lambda", string}, {~"Apply", {record, empty}}, {~"Let", string}, {~"Binary", binary}, {~"Integer", integer}, {~"String", string}, {~"Tail", {record, empty}}, {~"Cons", {record, empty}}, {~"Vacant", {record, empty}}, {~"Empty", {record, empty}}, {~"Extend", string}, {~"Select", string}, {~"Overwrite", string}, {~"Tag", string}, {~"Case", string}, {~"NoCases", {record, empty}}, {~"Perform", string}, {~"Handle", string}, {~"Builtin", string}, {~"Reference", reference()}])}.


-module(lustre@internals@ref).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([from/1, equal/2, equal_lists/2]).
-export_type([ref/0]).
-moduledoc(false).

-type ref() :: any().

-spec from(any()) -> ref().
-doc(false).
from(Value) ->
    gleam@function:identity(Value).

-spec equal(ref(), ref()) -> boolean().
-doc(false).
equal(A, B) ->
    A =:= B.

-spec equal_lists(list(ref()), list(ref())) -> boolean().
-doc(false).
equal_lists(Xs, Ys) ->
    case {Xs, Ys} of
        {[], []} ->
            true;

        {[], _} ->
            false;

        {_, []} ->
            false;

        {[X | Xs@1], [Y | Ys@1]} ->
            case equal(X, Y) of
                true ->
                    equal_lists(Xs@1, Ys@1);

                false ->
                    false
            end
    end.


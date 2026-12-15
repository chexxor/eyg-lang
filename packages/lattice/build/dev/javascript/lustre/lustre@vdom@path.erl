-module(lustre@vdom@path).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([to_string/1, matches/2, split_subtree_path/1, add/3, subtree/1, event/2, child/1]).
-export_type([path/0]).
-moduledoc(false).

-opaque path() :: root | {key, binary(), path()} | {index, integer(), path()} | {subtree, path()}.

-spec finish_to_string(list(binary())) -> binary().
-doc(false).
finish_to_string(Acc) ->
    case Acc of
        [] ->
            ~"";

        [_ | Segments] ->
            erlang:list_to_binary(Segments)
    end.

-spec do_to_string(boolean(), path(), list(binary())) -> binary().
-doc(false).
do_to_string(Full, Path, Acc) ->
    case Path of
        root ->
            finish_to_string(Acc);

        {key, Key, Parent} ->
            do_to_string(Full, Parent, [~"\t", Key | Acc]);

        {index, Index, Parent@1} ->
            Acc@1 = [~"\t", erlang:integer_to_binary(Index) | Acc],
            do_to_string(Full, Parent@1, Acc@1);

        {subtree, _} when not Full ->
            finish_to_string(Acc);

        {subtree, Parent@2} ->
            case Acc of
                [] ->
                    do_to_string(Full, Parent@2, Acc);

                [_ | Acc@2] ->
                    do_to_string(Full, Parent@2, [~"\r" | Acc@2])
            end
    end.

-spec to_string(path()) -> binary().
-doc(false).
to_string(Path) ->
    do_to_string(true, Path, []).

-spec do_matches(binary(), list(binary())) -> boolean().
-doc(false).
do_matches(Path, Candidates) ->
    case Candidates of
        [] ->
            false;

        [Candidate | Rest] ->
            case gleam_stdlib:string_starts_with(Path, Candidate) of
                true ->
                    true;

                false ->
                    do_matches(Path, Rest)
            end
    end.

-spec matches(path(), list(binary())) -> boolean().
-doc(false).
matches(Path, Candidates) ->
    case Candidates of
        [] ->
            false;

        _ ->
            do_matches(to_string(Path), Candidates)
    end.

-spec split_subtree_path(binary()) -> list(binary()).
-doc(false).
split_subtree_path(Path) ->
    gleam@string:split(Path, ~"\r").

-spec add(path(), integer(), binary()) -> path().
-doc(false).
add(Parent, Index, Key) ->
    case Key of
        ~"" ->
            {index, Index, Parent};

        _ ->
            {key, Key, Parent}
    end.

-spec subtree(path()) -> path().
-doc(false).
subtree(Path) ->
    {subtree, Path}.

-spec event(path(), binary()) -> binary().
-doc(false).
event(Path, Event) ->
    do_to_string(false, Path, [~"\n", Event]).

-spec child(path()) -> binary().
-doc(false).
child(Path) ->
    do_to_string(false, Path, []).


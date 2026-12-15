-module(lustre@internals@constants).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([singleton_list/1]).
-moduledoc(false).

-spec singleton_list(FHZ) -> list(FHZ).
-doc(false).
singleton_list(Item) ->
    [Item].


-module(eyg@analysis@inference@levels_j@contextual).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([pure/0, unpure/0, with_effect/4, with_effects/2, with_expected_type/2, q/1, fix/0, builtins/0, handle/1, nocases/0, case_/1, bind/2, ftv/1, do_infer/5, check/2, check_with_references/3, all_errors/1, missing_references/1, info_at/2, type_at/2, scope_at/2, count_args/1, arity_at/2, type_/1, poly_type/1]).
-export_type([context/0, analysis/1, node_info/0, step/1]).

-type context() :: {context, list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})}), eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), gleam@option:option(eyg@analysis@type_@isomorphic:type(integer()))}.

-type analysis(KNE) :: {analysis, gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), {eyg@ir@tree:expression({{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}), {{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}}, {eyg@ir@tree:expression(KNE), KNE}}.

-type node_info() :: {node_info, {ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}.

-type step(KNF) :: {done, KNF} | {lookup, eyg@ir@tree:reference_(), fun(({ok, eyg@analysis@type_@isomorphic:type({boolean(), integer()})} | {error, nil}) -> step(KNF))}.

-spec pure() -> context().
-doc(~" pure creates a new inference context to infer an expression with no effects.
 Any effect from the expression will be a type error").
pure() ->
    Bindings = maps:new(),
    {context, [], empty, 1, Bindings, none}.

-spec unpure() -> context().
-doc(~" unpure creates a new inference context which accepts any effect.").
unpure() ->
    Bindings = maps:new(),
    {T, Bindings@1} = eyg@analysis@type_@binding:mono(1, Bindings),
    {context, [], T, 1, Bindings@1, none}.

-spec with_effect(context(), binary(), eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())) -> context().
with_effect(Context, Label, Lift, Lower) ->
    {context, _, Eff, _, _, _} = Context,
    Eff@1 = {effect_extend, Label, {Lift, Lower}, Eff},
    {context, erlang:element(2, Context), Eff@1, erlang:element(4, Context), erlang:element(5, Context), erlang:element(6, Context)}.

-spec with_effects(context(), list({binary(), {eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())}})) -> context().
with_effects(Context, Effects) ->
    gleam@list:fold_right(Effects, Context, fun(Context@1, Effect) ->
        {Label, {Lift, Lower}} = Effect,
        with_effect(Context@1, Label, Lift, Lower)
    end).

-spec with_expected_type(context(), eyg@analysis@type_@isomorphic:type(integer())) -> context().
-doc(~" Require the expression's result to match this monotype. The caller must
 register its variables in the context's bindings, as with scope and effect
 types. Calling this again replaces the previous expectation.").
with_expected_type(Context, Expected) ->
    {context, erlang:element(2, Context), erlang:element(3, Context), erlang:element(4, Context), erlang:element(5, Context), {some, Expected}}.

-spec check_expected_type(analysis(KTW), eyg@analysis@type_@isomorphic:type(integer()), integer()) -> analysis(KTW).
check_expected_type(Analysis, Expected, Level) ->
    {analysis, Bindings, Tree, _} = Analysis,
    {Expression, {Result, Type_, Eff, Env}} = Tree,
    case eyg@analysis@type_@binding@unify:unify_with_bindings(Type_, Expected, Level, Bindings) of
        {ok, Bindings@1} ->
            {analysis, Bindings@1, erlang:element(3, Analysis), erlang:element(4, Analysis)};

        {error, {Reason, Bindings@2}} ->
            Result@1 = case Result of
                {ok, nil} ->
                    {error, Reason};

                {error, _} ->
                    Result
            end,
            Tree@1 = {Expression, {Result@1, Type_, Eff, Env}},
            {analysis, Bindings@2, Tree@1, erlang:element(4, Analysis)}
    end.

-spec open_effect(eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> {eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}.
open_effect(Eff, Level, Bindings) ->
    case Eff of
        empty ->
            eyg@analysis@type_@binding:mono(Level, Bindings);

        {effect_extend, Label, Type_, Eff@1} ->
            {Eff@2, Bindings@1} = open_effect(Eff@1, Level, Bindings),
            {{effect_extend, Label, Type_, Eff@2}, Bindings@1};

        Other ->
            {Other, Bindings}
    end.

-spec open(eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> {eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}.
open(Type_, Level, Bindings) ->
    case Type_ of
        {'fun', Args, Eff, Ret} ->
            {Eff@1, Bindings@1} = open_effect(Eff, Level, Bindings),
            {Ret@1, Bindings@2} = open(Ret, Level, Bindings@1),
            {{'fun', Args, Eff@1, Ret@1}, Bindings@2};

        Other ->
            {Other, Bindings}
    end.

-spec prim(eyg@analysis@type_@isomorphic:type({boolean(), integer()}), KQY, KQZ, integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), KRC) -> step({gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), eyg@analysis@type_@isomorphic:type(integer()), KQZ, {KRC, {{ok, nil} | {error, any()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(any()), KQY}}}).
prim(Scheme, Env, Eff, Level, Bindings, Exp) ->
    {Type_, Bindings@1} = eyg@analysis@type_@binding:instantiate(Scheme, Level, Bindings),
    {T, Bindings@2} = open(Type_, Level, Bindings@1),
    Meta = {{ok, nil}, Type_, empty, Env},
    {done, {Bindings@2, T, Eff, {Exp, Meta}}}.

-spec lookup_ref(eyg@ir@tree:reference_(), KQS, KQT, integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> step({gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), eyg@analysis@type_@isomorphic:type(integer()), KQT, {eyg@ir@tree:expression(any()), {{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(any()), KQS}}}).
lookup_ref(Reference, Env, Eff, Level, Bindings) ->
    {lookup, Reference, fun(Result) ->
        case Result of
            {ok, Poly} ->
                prim(Poly, Env, Eff, Level, Bindings, {reference, Reference});

            {error, nil} ->
                {Type_, Bindings@1} = eyg@analysis@type_@binding:mono(Level, Bindings),
                Meta = {{error, {missing_reference, Reference}}, Type_, empty, Env},
                {done, {Bindings@1, Type_, Eff, {{reference, Reference}, Meta}}}
        end
    end}.

-spec pure2(eyg@analysis@type_@isomorphic:type(KWA), eyg@analysis@type_@isomorphic:type(KWA), eyg@analysis@type_@isomorphic:type(KWA)) -> eyg@analysis@type_@isomorphic:type(KWA).
pure2(Arg1, Arg2, Ret) ->
    {'fun', Arg1, empty, {'fun', Arg2, empty, Ret}}.

-spec q(KRQ) -> eyg@analysis@type_@isomorphic:type({boolean(), KRQ}).
q(I) ->
    {var, {true, I}}.

-spec pure1(eyg@analysis@type_@isomorphic:type(KWD), eyg@analysis@type_@isomorphic:type(KWD)) -> eyg@analysis@type_@isomorphic:type(KWD).
pure1(Arg1, Ret) ->
    {'fun', Arg1, empty, Ret}.

-spec pure3(eyg@analysis@type_@isomorphic:type(KWJ), eyg@analysis@type_@isomorphic:type(KWJ), eyg@analysis@type_@isomorphic:type(KWJ), eyg@analysis@type_@isomorphic:type(KWJ)) -> eyg@analysis@type_@isomorphic:type(KWJ).
pure3(Arg1, Arg2, Arg3, Ret) ->
    {'fun', Arg1, empty, {'fun', Arg2, empty, {'fun', Arg3, empty, Ret}}}.

-spec fix() -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
fix() ->
    Self = {'fun', q(0), q(1), q(2)},
    {'fun', {'fun', Self, empty, Self}, empty, Self}.

-spec builtins() -> list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})}).
builtins() ->
    [{~"equal", pure2(q(0), q(0), {union, {row_extend, ~"True", {record, empty}, {row_extend, ~"False", {record, empty}, empty}}})}, {~"fix", fix()}, {~"never", pure1(never, q(1))}, {~"int_compare", begin
        Return = eyg@analysis@type_@isomorphic:union([{~"Lt", {record, empty}}, {~"Eq", {record, empty}}, {~"Gt", {record, empty}}]),
        pure2(integer, integer, Return)
    end}, {~"int_add", pure2(integer, integer, integer)}, {~"int_subtract", pure2(integer, integer, integer)}, {~"int_multiply", pure2(integer, integer, integer)}, {~"int_divide", pure2(integer, integer, eyg@analysis@type_@isomorphic:result(integer, {record, empty}))}, {~"int_absolute", pure1(integer, integer)}, {~"int_parse", pure1(string, eyg@analysis@type_@isomorphic:result(integer, {record, empty}))}, {~"int_to_string", pure1(integer, string)}, {~"string_append", pure2(string, string, string)}, {~"string_split", begin
        Return@1 = eyg@analysis@type_@isomorphic:record([{~"head", string}, {~"tail", {list, string}}]),
        pure2(string, string, Return@1)
    end}, {~"string_split_once", begin
        Return@2 = eyg@analysis@type_@isomorphic:record([{~"pre", string}, {~"post", string}]),
        pure2(string, string, eyg@analysis@type_@isomorphic:result(Return@2, {record, empty}))
    end}, {~"string_replace", pure3(string, string, string, string)}, {~"string_uppercase", pure1(string, string)}, {~"string_lowercase", pure1(string, string)}, {~"string_starts_with", pure2(string, string, {union, {row_extend, ~"True", {record, empty}, {row_extend, ~"False", {record, empty}, empty}}})}, {~"string_ends_with", pure2(string, string, {union, {row_extend, ~"True", {record, empty}, {row_extend, ~"False", {record, empty}, empty}}})}, {~"string_length", pure1(string, integer)}, {~"string_to_binary", pure1(string, binary)}, {~"string_from_binary", pure1(binary, eyg@analysis@type_@isomorphic:result(string, {record, empty}))}, {~"binary_from_integers", pure1({list, integer}, binary)}, {~"binary_size", pure1(binary, integer)}, {~"binary_concat", pure2(binary, binary, binary)}, {~"binary_compare", begin
        Return@3 = eyg@analysis@type_@isomorphic:union([{~"Lt", {record, empty}}, {~"Eq", {record, empty}}, {~"Gt", {record, empty}}]),
        pure2(binary, binary, Return@3)
    end}, {~"binary_fold", begin
        Acc = q(1),
        Eff = q(2),
        Reducer = {'fun', integer, Eff, {'fun', Acc, Eff, Acc}},
        pure2(binary, Acc, {'fun', Reducer, Eff, Acc})
    end}, {~"list_pop", begin
        Return@4 = eyg@analysis@type_@isomorphic:record([{~"head", q(0)}, {~"tail", {list, q(0)}}]),
        pure1({list, q(0)}, eyg@analysis@type_@isomorphic:result(Return@4, {record, empty}))
    end}, {~"list_fold", begin
        El = q(0),
        Acc@1 = q(1),
        Eff@1 = q(2),
        Reducer@1 = {'fun', El, Eff@1, {'fun', Acc@1, Eff@1, Acc@1}},
        pure2({list, El}, Acc@1, {'fun', Reducer@1, Eff@1, Acc@1})
    end}].

-spec builtin(binary()) -> {ok, eyg@analysis@type_@isomorphic:type({boolean(), integer()})} | {error, nil}.
builtin(Name) ->
    gleam@list:key_find(builtins(), Name).

-spec handle(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
handle(Label) ->
    Lift = q(0),
    Reply = q(1),
    Tail = q(2),
    Return = q(3),
    Kont = {'fun', Reply, Tail, Return},
    Handler = {'fun', Lift, empty, {'fun', Kont, Tail, Return}},
    Exec = {'fun', {record, empty}, {effect_extend, Label, {Lift, Reply}, Tail}, Return},
    {'fun', Handler, empty, {'fun', Exec, Tail, Return}}.

-spec perform(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
perform(L) ->
    {'fun', q(0), {effect_extend, L, {q(0), q(1)}, empty}, q(1)}.

-spec nocases() -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
nocases() ->
    pure1({union, empty}, q(0)).

-spec case_(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
case_(Label) ->
    Inner = q(0),
    Eff = q(1),
    Return = q(2),
    Tail = q(3),
    Input = {union, {row_extend, Label, Inner, Tail}},
    Branch = {'fun', Inner, Eff, Return},
    Otherwise = {'fun', {union, Tail}, Eff, Return},
    Exec = {'fun', Input, Eff, Return},
    pure2(Branch, Otherwise, Exec).

-spec tag(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
tag(L) ->
    pure1(q(0), {union, {row_extend, L, q(0), q(1)}}).

-spec select(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
select(L) ->
    pure1({record, {row_extend, L, q(0), q(1)}}, q(0)).

-spec overwrite(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
overwrite(L) ->
    pure2(q(0), {record, {row_extend, L, q(1), q(2)}}, {record, {row_extend, L, q(0), q(2)}}).

-spec extend(binary()) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
extend(L) ->
    pure2(q(0), {record, q(1)}, {record, {row_extend, L, q(0), q(1)}}).

-spec cons() -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
cons() ->
    pure2(q(0), {list, q(0)}, {list, q(0)}).

-spec bind(step(KQF), fun((KQF) -> step(KQH))) -> step(KQH).
bind(Step, F) ->
    case Step of
        {done, Value} ->
            F(Value);

        {lookup, Reference, Resume} ->
            {lookup, Reference, fun(Answer) ->
                bind(Resume(Answer), F)
            end}
    end.

-spec ftv(eyg@analysis@type_@isomorphic:type(LGC)) -> gleam@set:set(LGC).
ftv(Type_) ->
    case Type_ of
        {var, X} ->
            gleam@set:from_list([X]);

        {'fun', Arg, Eff, Ret} ->
            gleam@set:union(ftv(Arg), gleam@set:union(ftv(Eff), ftv(Ret)));

        integer ->
            gleam@set:new();

        binary ->
            gleam@set:new();

        string ->
            gleam@set:new();

        {list, El} ->
            ftv(El);

        {record, Rows} ->
            ftv(Rows);

        {union, Inner} ->
            ftv(Inner);

        empty ->
            gleam@set:new();

        {row_extend, _, Field, Tail} ->
            gleam@set:union(ftv(Field), ftv(Tail));

        {effect_extend, _, {Lift, Reply}, Tail@1} ->
            gleam@set:union(ftv(Lift), gleam@set:union(ftv(Reply), ftv(Tail@1)));

        never ->
            gleam@set:new();

        {promise, Inner@1} ->
            ftv(Inner@1)
    end.

-spec eff_tail(eyg@analysis@type_@isomorphic:type(LGN)) -> {{ok, LGN} | {error, nil}, eyg@analysis@type_@isomorphic:type(LGN)}.
eff_tail(Eff) ->
    case Eff of
        {var, X} ->
            {{ok, X}, empty};

        {effect_extend, L, F, Tail} ->
            {Result, Tail@1} = eff_tail(Tail),
            {Result, {effect_extend, L, F, Tail@1}};

        _ ->
            {{error, nil}, Eff}
    end.

-spec close_eff(eyg@analysis@type_@isomorphic:type(LHC), eyg@analysis@type_@isomorphic:type(LHC), eyg@analysis@type_@isomorphic:type(LHC), integer(), gleam@dict:dict(LHC, eyg@analysis@type_@binding:binding())) -> eyg@analysis@type_@isomorphic:type(LHC).
close_eff(Arg, Eff, Ret, Level, Bindings) ->
    {Last, Mapped} = eff_tail(Eff),
    case Last of
        {ok, I} ->
            case gleam_stdlib:map_get(Bindings, I) of
                {ok, {unbound, L}} ->
                    case not gleam@set:contains(gleam@set:union(ftv(Arg), ftv(Ret)), I) andalso (L > Level) of
                        true ->
                            Mapped;

                        false ->
                            Eff
                    end;

                _value ->
                    erlang:error(#{
                        gleam_error => let_assert,
                        message => ~"Pattern match failed, no pattern matched the value.",
                        file => ~"src/eyg/analysis/inference/levels_j/contextual.gleam",
                        module => ~"eyg/analysis/inference/levels_j/contextual",
                        function => ~"close_eff",
                        line => 279,
                        value => _value,
                        start => 7821,
                        'end' => 7878,
                        pattern_start => 7832,
                        pattern_end => 7854
                    })
            end;

        {error, nil} ->
            Eff
    end.

-spec close(eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> eyg@analysis@type_@isomorphic:type(integer()).
close(Type_, Level, Bindings) ->
    case eyg@analysis@type_@binding:resolve(Type_, Bindings) of
        {'fun', Arg, Eff, Ret} ->
            Eff@1 = close_eff(Arg, Eff, Ret, Level, Bindings),
            {'fun', Arg, Eff@1, close(Ret, Level, Bindings)};

        _ ->
            Type_
    end.

-spec do_infer({eyg@ir@tree:expression(LPW), LPW}, list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})}), eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> step({gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), {eyg@ir@tree:expression({{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}), {{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}}}).
do_infer(Source, Env, Eff, Level, Bindings) ->
    {Exp, _} = Source,
    case Exp of
        {variable, X} ->
            case gleam@list:key_find(Env, X) of
                {ok, Scheme} ->
                    {Type_, Bindings@1} = eyg@analysis@type_@binding:instantiate(Scheme, Level, Bindings),
                    {Type_@1, Bindings@2} = open(Type_, Level, Bindings@1),
                    Meta = {{ok, nil}, Type_@1, empty, Env},
                    {done, {Bindings@2, Type_@1, Eff, {{variable, X}, Meta}}};

                {error, nil} ->
                    {Type_@2, Bindings@3} = eyg@analysis@type_@binding:mono(Level, Bindings),
                    Meta@1 = {{error, {missing_variable, X}}, Type_@2, empty, Env},
                    {done, {Bindings@3, Type_@2, Eff, {{variable, X}, Meta@1}}}
            end;

        {lambda, X@1, Body} ->
            {Type_x, Bindings@4} = eyg@analysis@type_@binding:mono(Level, Bindings),
            case Type_x of
                {var, I} ->
                    Scheme_x = {var, {false, I}},
                    Level@1 = Level + 1,
                    {Type_eff, Bindings@5} = eyg@analysis@type_@binding:mono(Level@1, Bindings@4),
                    bind(do_infer(Body, [{X@1, Scheme_x} | Env], Type_eff, Level@1, Bindings@5), fun(_use0) ->
                        {Bindings@6, Type_r, Type_eff@1, Inner} = _use0,
                        Type_@3 = {'fun', Type_x, Type_eff@1, Type_r},
                        Level@2 = Level@1 - 1,
                        Record = close(Type_@3, Level@2, Bindings@6),
                        Meta@2 = {{ok, nil}, Record, empty, Env},
                        {done, {Bindings@6, Type_@3, Eff, {{lambda, X@1, Inner}, Meta@2}}}
                    end);

                _value ->
                    erlang:error(#{
                        gleam_error => let_assert,
                        message => ~"Pattern match failed, no pattern matched the value.",
                        file => ~"src/eyg/analysis/inference/levels_j/contextual.gleam",
                        module => ~"eyg/analysis/inference/levels_j/contextual",
                        function => ~"do_infer",
                        line => 338,
                        value => _value,
                        start => 9469,
                        'end' => 9497,
                        pattern_start => 9480,
                        pattern_end => 9488
                    })
            end;

        {apply, Fun, Arg} ->
            Level@2 = Level + 1,
            bind(do_infer(Fun, Env, Eff, Level@2, Bindings), fun(_use0) ->
                {Bindings@6, Ty_fun, Eff@1, Fun@1} = _use0,
                bind(do_infer(Arg, Env, Eff@1, Level@2, Bindings@6), fun(_use0@1) ->
                    {Bindings@7, Ty_arg, Eff@2, Arg@1} = _use0@1,
                    {Ty_ret, Bindings@8} = eyg@analysis@type_@binding:mono(Level@2, Bindings@7),
                    {Test_eff, Bindings@9} = eyg@analysis@type_@binding:mono(Level@2, Bindings@8),
                    {Bindings@10, Result} = case eyg@analysis@type_@binding@unify:unify_with_bindings({'fun', Ty_arg, Test_eff, Ty_ret}, Ty_fun, Level@2, Bindings@9) of
                        {ok, Bindings@11} ->
                            {Bindings@11, {ok, nil}};

                        {error, {Reason, Bindings@12}} ->
                            {Bindings@12, {error, Reason}}
                    end,
                    Level@3 = Level@2 - 1,
                    {Last, Mapped} = eff_tail(eyg@analysis@type_@binding:resolve(Test_eff, Bindings@10)),
                    Raised = case Last of
                        {error, nil} ->
                            Test_eff;

                        {ok, I@1} ->
                            case gleam_stdlib:map_get(Bindings@10, I@1) of
                                {ok, Binding} ->
                                    Level@4 = Level@3 - 1,
                                    case Binding of
                                        {unbound, L} when L > Level@4 ->
                                            Mapped;

                                        _ ->
                                            Test_eff
                                    end;

                                _value@1 ->
                                    erlang:error(#{
                                        gleam_error => let_assert,
                                        message => ~"Pattern match failed, no pattern matched the value.",
                                        file => ~"src/eyg/analysis/inference/levels_j/contextual.gleam",
                                        module => ~"eyg/analysis/inference/levels_j/contextual",
                                        function => ~"do_infer",
                                        line => 399,
                                        value => _value@1,
                                        start => 11381,
                                        'end' => 11427,
                                        pattern_start => 11392,
                                        pattern_end => 11403
                                    })
                            end
                    end,
                    {Bindings@13, Result@1} = case eyg@analysis@type_@binding@unify:unify_with_bindings(Test_eff, Eff@2, Level@3, Bindings@10) of
                        {ok, Bindings@14} ->
                            {Bindings@14, Result};

                        {error, {Reason@1, Bindings@15}} ->
                            {Bindings@15, case Result of
                                {ok, nil} ->
                                    {error, Reason@1};

                                {error, Reason@2} ->
                                    {error, Reason@2}
                            end}
                    end,
                    Record = close(Ty_ret, Level@3, Bindings@13),
                    Meta@2 = {Result@1, Record, Raised, Env},
                    {done, {Bindings@13, Ty_ret, Eff@2, {{apply, Fun@1, Arg@1}, Meta@2}}}
                end)
            end);

        {'let', Label, Value, Then} ->
            Level@3 = Level + 1,
            bind(do_infer(Value, Env, Eff, Level@3, Bindings), fun(_use0) ->
                {Bindings@6, Ty_value, Eff@1, Value@1} = _use0,
                Level@4 = Level@3 - 1,
                Sch_value = eyg@analysis@type_@binding:gen(close(Ty_value, Level@4, Bindings@6), Level@4, Bindings@6),
                bind(do_infer(Then, [{Label, Sch_value} | Env], Eff@1, Level@4, Bindings@6), fun(_use0@1) ->
                    {Bindings@7, Ty_then, Eff@2, Then@1} = _use0@1,
                    Meta@2 = {{ok, nil}, Ty_then, empty, Env},
                    {done, {Bindings@7, Ty_then, Eff@2, {{'let', Label, Value@1, Then@1}, Meta@2}}}
                end)
            end);

        vacant ->
            {Type_@3, Bindings@6} = eyg@analysis@type_@binding:mono(Level, Bindings),
            Meta@2 = {{error, todo}, Type_@3, empty, Env},
            {done, {Bindings@6, Type_@3, Eff, {vacant, Meta@2}}};

        {integer, Value@1} ->
            prim(integer, Env, Eff, Level, Bindings, {integer, Value@1});

        {binary, Value@2} ->
            prim(binary, Env, Eff, Level, Bindings, {binary, Value@2});

        {string, Value@3} ->
            prim(string, Env, Eff, Level, Bindings, {string, Value@3});

        tail ->
            prim({list, q(0)}, Env, Eff, Level, Bindings, tail);

        cons ->
            prim(cons(), Env, Eff, Level, Bindings, cons);

        empty ->
            prim({record, empty}, Env, Eff, Level, Bindings, empty);

        {extend, Label@1} ->
            prim(extend(Label@1), Env, Eff, Level, Bindings, {extend, Label@1});

        {overwrite, Label@2} ->
            prim(overwrite(Label@2), Env, Eff, Level, Bindings, {overwrite, Label@2});

        {select, Label@3} ->
            prim(select(Label@3), Env, Eff, Level, Bindings, {select, Label@3});

        {tag, Label@4} ->
            prim(tag(Label@4), Env, Eff, Level, Bindings, {tag, Label@4});

        {'case', Label@5} ->
            prim(case_(Label@5), Env, Eff, Level, Bindings, {'case', Label@5});

        no_cases ->
            prim(nocases(), Env, Eff, Level, Bindings, no_cases);

        {perform, Label@6} ->
            prim(perform(Label@6), Env, Eff, Level, Bindings, {perform, Label@6});

        {handle, Label@7} ->
            prim(handle(Label@7), Env, Eff, Level, Bindings, {handle, Label@7});

        {builtin, Id} ->
            case builtin(Id) of
                {ok, Poly} ->
                    prim(Poly, Env, Eff, Level, Bindings, {builtin, Id});

                {error, nil} ->
                    {Type_@4, Bindings@7} = eyg@analysis@type_@binding:mono(Level, Bindings),
                    Meta@3 = {{error, {missing_builtin, Id}}, Type_@4, empty, Env},
                    {done, {Bindings@7, Type_@4, Eff, {{builtin, Id}, Meta@3}}}
            end;

        {reference, Reference} ->
            lookup_ref(Reference, Env, Eff, Level, Bindings)
    end.

-spec check(context(), {eyg@ir@tree:expression(KNQ), KNQ}) -> step(analysis(KNQ)).
check(Context, Source) ->
    {context, Env, Eff, Level, Bindings, Expected_type} = Context,
    bind(do_infer(Source, Env, Eff, Level, Bindings), fun(_use0) ->
        {Bindings@1, _, _, Tree} = _use0,
        Analysis = {analysis, Bindings@1, Tree, Source},
        {done, case Expected_type of
            none ->
                Analysis;

            {some, Expected} ->
                check_expected_type(Analysis, Expected, Level)
        end}
    end).

-spec loop_with_references(step(KOF), gleam@dict:dict(multiformats@cid@v1:cid(), eyg@analysis@type_@isomorphic:type({boolean(), integer()}))) -> KOF.
loop_with_references(Step, Refs) ->
    case Step of
        {done, Analysis} ->
            Analysis;

        {lookup, Reference, Resume} ->
            Result = case Reference of
                {content, Cid} ->
                    gleam_stdlib:map_get(Refs, Cid);

                {pinned, {release, _, _, Cid}} ->
                    gleam_stdlib:map_get(Refs, Cid);

                _ ->
                    {error, nil}
            end,
            loop_with_references(Resume(Result), Refs)
    end.

-spec check_with_references(context(), gleam@dict:dict(multiformats@cid@v1:cid(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})), {eyg@ir@tree:expression(KOA), KOA}) -> analysis(KOA).
check_with_references(Context, Refs, Source) ->
    loop_with_references(check(Context, Source), Refs).

-spec all_errors(analysis(LQV)) -> list({LQV, eyg@analysis@type_@binding@error:reason()}).
all_errors(Inference) ->
    {analysis, Bindings, Acc, Source} = Inference,
    Meta = eyg@ir@tree:get_annotation(Source),
    Info = eyg@ir@tree:get_annotation(Acc),
    case gleam@list:strict_zip(Meta, Info) of
        {ok, Info@1} ->
            _pipe = Info@1,
            gleam@list:filter_map(_pipe, fun(Pair) ->
                {Meta@1, {Result, _, _, _}} = Pair,
                case Result of
                    {ok, nil} ->
                        {error, nil};

                    {error, Reason} ->
                        {ok, {Meta@1, eyg@analysis@type_@binding@error:resolve(Reason, Bindings)}}
                end
            end);

        _value ->
            erlang:error(#{
                gleam_error => let_assert,
                message => ~"Pattern match failed, no pattern matched the value.",
                file => ~"src/eyg/analysis/inference/levels_j/contextual.gleam",
                module => ~"eyg/analysis/inference/levels_j/contextual",
                function => ~"all_errors",
                line => 131,
                value => _value,
                start => 3691,
                'end' => 3740,
                pattern_start => 3702,
                pattern_end => 3710
            })
    end.

-spec missing_references(analysis(any())) -> list(eyg@ir@tree:reference_()).
missing_references(Inference) ->
    eyg@analysis@type_@binding@error:missing_references(all_errors(Inference)).

-spec info_at(analysis(KOK), KOK) -> {ok, node_info()} | {error, nil}.
-doc(~" Looks up a node by its original annotation. An erroneous node still returns
 `Ok(NodeInfo(...))` with its error in `status` and its best-effort type.
 `Error(Nil)` means no matching annotation was found.").
info_at(Inference, Desired) ->
    {analysis, Bindings, Acc, Source} = Inference,
    Meta = eyg@ir@tree:get_annotation(Source),
    Info = eyg@ir@tree:get_annotation(Acc),
    case gleam@list:strict_zip(Meta, Info) of
        {ok, Info@1} ->
            _pipe = Info@1,
            gleam@list:find_map(_pipe, fun(Pair) ->
                {Meta@1, Info@2} = Pair,
                case Meta@1 =:= Desired of
                    true ->
                        {Status, Type_, Effect, Scope} = Info@2,
                        {ok, {node_info, gleam@result:map_error(Status, fun(_capture) ->
                            eyg@analysis@type_@binding@error:resolve(_capture, Bindings)
                        end), eyg@analysis@type_@binding:resolve(Type_, Bindings), eyg@analysis@type_@binding:resolve(Effect, Bindings), Scope}};

                    false ->
                        {error, nil}
                end
            end);

        _value ->
            erlang:error(#{
                gleam_error => let_assert,
                message => ~"Pattern match failed, no pattern matched the value.",
                file => ~"src/eyg/analysis/inference/levels_j/contextual.gleam",
                module => ~"eyg/analysis/inference/levels_j/contextual",
                function => ~"info_at",
                line => 161,
                value => _value,
                start => 4708,
                'end' => 4757,
                pattern_start => 4719,
                pattern_end => 4727
            })
    end.

-spec type_at(analysis(KOQ), KOQ) -> {ok, eyg@analysis@type_@isomorphic:type(integer())} | {error, nil}.
type_at(Inference, Desired) ->
    gleam@result:'try'(info_at(Inference, Desired), fun(Info) ->
        {ok, erlang:element(3, Info)}
    end).

-spec scope_at(analysis(KOU), KOU) -> {ok, list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})} | {error, nil}.
scope_at(Inference, Desired) ->
    gleam@result:'try'(info_at(Inference, Desired), fun(Info) ->
        {ok, erlang:element(5, Info)}
    end).

-spec do_count_args(eyg@analysis@type_@isomorphic:type(any()), integer()) -> integer().
do_count_args(Type_, Acc) ->
    case Type_ of
        {'fun', _, _, Return} ->
            do_count_args(Return, Acc + 1);

        _ ->
            Acc
    end.

-spec count_args(eyg@analysis@type_@isomorphic:type(any())) -> {ok, integer()} | {error, nil}.
count_args(Type_) ->
    case Type_ of
        {'fun', _, _, Return} ->
            {ok, do_count_args(Return, 1)};

        _ ->
            {error, nil}
    end.

-spec arity_at(analysis(KOY), KOY) -> {ok, integer()} | {error, nil}.
arity_at(Inference, Desired) ->
    gleam@result:'try'(type_at(Inference, Desired), fun(Type_) ->
        count_args(Type_)
    end).

-spec type_(analysis(any())) -> eyg@analysis@type_@isomorphic:type(integer()).
-doc(~" Returns the top type from the analysis over an expression").
type_(Inference) ->
    {analysis, Bindings, Acc, _} = Inference,
    {_, {_, Type_, _, _}} = Acc,
    eyg@analysis@type_@binding:resolve(Type_, Bindings).

-spec poly_type(analysis(any())) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
poly_type(Inference) ->
    {analysis, Bindings, Acc, _} = Inference,
    {_, {_, Type_, _, _}} = Acc,
    Mono = eyg@analysis@type_@binding:resolve(Type_, Bindings),
    eyg@analysis@type_@binding:gen(Mono, 0, Bindings).


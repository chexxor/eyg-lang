-record(context, {
    env :: list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})}),
    eff :: eyg@analysis@type_@isomorphic:type(integer()),
    level :: integer(),
    bindings :: gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()),
    expected_type :: gleam@option:option(eyg@analysis@type_@isomorphic:type(integer()))
}).

-record(analysis, {
    bindings :: gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()),
    tree :: {eyg@ir@tree:expression({{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}), {{ok, nil} | {error, eyg@analysis@type_@binding@error:reason()}, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})}},
    original :: {eyg@ir@tree:expression(any()), any()}
}).

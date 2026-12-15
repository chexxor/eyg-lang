-record(operation, {
    method :: gleam@http:method(),
    path :: binary(),
    'query' :: gleam@option:option(binary()),
    headers :: list({binary(), binary()}),
    body :: any()
}).

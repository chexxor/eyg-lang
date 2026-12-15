-record(closure, {
    param :: binary(),
    body :: {eyg@ir@tree:expression(any()), any()},
    env :: list({binary(), eyg@interpreter@value:value(any(), any())})
}).

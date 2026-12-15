-record(simulation, {
    update :: fun((any(), any()) -> {any(), lustre@effect:effect(any())}),
    view :: fun((any()) -> lustre@vdom@vnode:element(any())),
    history :: lustre@dev@simulate:history(any(), any()),
    html :: lustre@vdom@vnode:element(any())
}).

import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { None, Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../gleam_stdlib/gleam/result.mjs";
import * as $listx from "../../gleam_x/gleam/listx.mjs";
import * as $v1 from "../../multiformats/multiformats/cid/v1.mjs";
import * as $non_empty_list from "../../non_empty_list/non_empty_list.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  toBitArray,
} from "../gleam.mjs";
import * as $e from "../morph/editable.mjs";
import * as $p from "../morph/projection.mjs";

export class NeedString extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const MaybeString$NeedString = ($0) => new NeedString($0);
export const MaybeString$isNeedString = (value) => value instanceof NeedString;
export const MaybeString$NeedString$0 = (value) => value[0];

export class NoString extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const MaybeString$NoString = ($0) => new NoString($0);
export const MaybeString$isNoString = (value) => value instanceof NoString;
export const MaybeString$NoString$0 = (value) => value[0];

const vacant = $e.Expression$Vacant$const;

export function list(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let item = focus[0];
    return new Ok(
      [
        new $p.Exp(item),
        listPrepend(
          new $p.ListItem(
            $List$Empty$const,
            $List$Empty$const,
            Option$None$const,
          ),
          zoom,
        ),
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function delete$(loop$zip) {
  while (true) {
    let zip = loop$zip;
    let focus = zip[0];
    let zoom = zip[1];
    if (zoom instanceof $Empty) {
      if (focus instanceof $p.Exp) {
        let x = focus[0];
        if (!(x instanceof $e.Vacant)) {
          return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
        } else {
          return $p.step(zip);
        }
      } else if (focus instanceof $p.Assign) {
        let $ = focus.post;
        if ($ instanceof $Empty) {
          let $1 = focus.pre;
          if ($1 instanceof $Empty) {
            let $2 = focus.focus;
            if ($2 instanceof $p.AssignStatement) {
              let zoom$1 = zoom;
              let then$ = focus.tail;
              return new Ok([new $p.Exp(then$), zoom$1]);
            } else if ($2 instanceof $p.AssignField) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignPattern(new $e.Bind("_")),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignField(l, x, pre_p, $List$Empty$const),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignField(l, x, pre_p, post_p),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else if ($2 instanceof $p.AssignBind) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignPattern(new $e.Bind("_")),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignBind(l, x, pre_p, post_p),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              return $p.step(zip);
            }
          } else {
            let $2 = focus.focus;
            if ($2 instanceof $p.AssignStatement) {
              let zoom$1 = zoom;
              let then$ = focus.tail;
              let pre = $1.tail;
              let pattern = $1.head[0];
              let value = $1.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignStatement(pattern),
                    value,
                    pre,
                    $List$Empty$const,
                    then$,
                  ),
                  zoom$1,
                ],
              );
            } else if ($2 instanceof $p.AssignField) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignPattern(new $e.Bind("_")),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignField(l, x, pre_p, $List$Empty$const),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignField(l, x, pre_p, post_p),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else if ($2 instanceof $p.AssignBind) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignPattern(new $e.Bind("_")),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let value = focus.value;
                  let pre = $1;
                  let post = $;
                  let then$ = focus.tail;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.Assign(
                        new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                        value,
                        pre,
                        post,
                        then$,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignBind(l, x, pre_p, post_p),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              return $p.step(zip);
            }
          }
        } else {
          let $1 = focus.focus;
          if ($1 instanceof $p.AssignStatement) {
            let zoom$1 = zoom;
            let pre = focus.pre;
            let then$ = focus.tail;
            let post = $.tail;
            let pattern = $.head[0];
            let value = $.head[1];
            return new Ok(
              [
                new $p.Assign(
                  new $p.AssignStatement(pattern),
                  value,
                  pre,
                  post,
                  then$,
                ),
                zoom$1,
              ],
            );
          } else if ($1 instanceof $p.AssignField) {
            let $2 = $1.post;
            if ($2 instanceof $Empty) {
              let $3 = $1.pre;
              if ($3 instanceof $Empty) {
                let value = focus.value;
                let pre = focus.pre;
                let post = $;
                let then$ = focus.tail;
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignPattern(new $e.Bind("_")),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              } else {
                let value = focus.value;
                let pre = focus.pre;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignField(l, x, pre_p, $List$Empty$const),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let value = focus.value;
              let pre = focus.pre;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $1.pre;
              let post_p = $2.tail;
              let l = $2.head[0];
              let x = $2.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignField(l, x, pre_p, post_p),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else if ($1 instanceof $p.AssignBind) {
            let $2 = $1.post;
            if ($2 instanceof $Empty) {
              let $3 = $1.pre;
              if ($3 instanceof $Empty) {
                let value = focus.value;
                let pre = focus.pre;
                let post = $;
                let then$ = focus.tail;
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignPattern(new $e.Bind("_")),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              } else {
                let value = focus.value;
                let pre = focus.pre;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let value = focus.value;
              let pre = focus.pre;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $1.pre;
              let post_p = $2.tail;
              let l = $2.head[0];
              let x = $2.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignBind(l, x, pre_p, post_p),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            return $p.step(zip);
          }
        }
      } else if (focus instanceof $p.FnParam) {
        let $ = focus.post;
        if ($ instanceof $Empty) {
          let $1 = focus.pre;
          if ($1 instanceof $Empty) {
            let $2 = focus.pattern;
            if ($2 instanceof $p.AssignField) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignPattern(new $e.Bind("_")),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignField(l, x, pre_p, $List$Empty$const),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignField(l, x, pre_p, post_p),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else if ($2 instanceof $p.AssignBind) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignPattern(new $e.Bind("_")),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignBind(l, x, pre_p, post_p),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              return $p.step(zip);
            }
          } else {
            let $2 = focus.pattern;
            if ($2 instanceof $p.AssignPattern) {
              let body = focus.body;
              let pattern = $1.head;
              let pre = $1.tail;
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignPattern(pattern),
                    pre,
                    $List$Empty$const,
                    body,
                  ),
                  zoom,
                ],
              );
            } else if ($2 instanceof $p.AssignField) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignPattern(new $e.Bind("_")),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignField(l, x, pre_p, $List$Empty$const),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignField(l, x, pre_p, post_p),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else if ($2 instanceof $p.AssignBind) {
              let $3 = $2.post;
              if ($3 instanceof $Empty) {
                let $4 = $2.pre;
                if ($4 instanceof $Empty) {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignPattern(new $e.Bind("_")),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                } else {
                  let pre = $1;
                  let post = $;
                  let body = focus.body;
                  let pre_p = $4.tail;
                  let l = $4.head[0];
                  let x = $4.head[1];
                  return new Ok(
                    [
                      new $p.FnParam(
                        new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                        pre,
                        post,
                        body,
                      ),
                      zoom,
                    ],
                  );
                }
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $2.pre;
                let post_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignBind(l, x, pre_p, post_p),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              return $p.step(zip);
            }
          }
        } else {
          let $1 = focus.pattern;
          if ($1 instanceof $p.AssignPattern) {
            let pre = focus.pre;
            let body = focus.body;
            let pattern = $.head;
            let post = $.tail;
            return new Ok(
              [
                new $p.FnParam(new $p.AssignPattern(pattern), pre, post, body),
                zoom,
              ],
            );
          } else if ($1 instanceof $p.AssignField) {
            let $2 = $1.post;
            if ($2 instanceof $Empty) {
              let $3 = $1.pre;
              if ($3 instanceof $Empty) {
                let pre = focus.pre;
                let post = $;
                let body = focus.body;
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignPattern(new $e.Bind("_")),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              } else {
                let pre = focus.pre;
                let post = $;
                let body = focus.body;
                let pre_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignField(l, x, pre_p, $List$Empty$const),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let pre = focus.pre;
              let post = $;
              let body = focus.body;
              let pre_p = $1.pre;
              let post_p = $2.tail;
              let l = $2.head[0];
              let x = $2.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignField(l, x, pre_p, post_p),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else if ($1 instanceof $p.AssignBind) {
            let $2 = $1.post;
            if ($2 instanceof $Empty) {
              let $3 = $1.pre;
              if ($3 instanceof $Empty) {
                let pre = focus.pre;
                let post = $;
                let body = focus.body;
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignPattern(new $e.Bind("_")),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              } else {
                let pre = focus.pre;
                let post = $;
                let body = focus.body;
                let pre_p = $3.tail;
                let l = $3.head[0];
                let x = $3.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let pre = focus.pre;
              let post = $;
              let body = focus.body;
              let pre_p = $1.pre;
              let post_p = $2.tail;
              let l = $2.head[0];
              let x = $2.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignBind(l, x, pre_p, post_p),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            return $p.step(zip);
          }
        }
      } else if (focus instanceof $p.Label) {
        let $ = focus.post;
        if ($ instanceof $Empty) {
          let $1 = focus.pre;
          if ($1 instanceof $Empty) {
            let $2 = focus.for;
            if ($2 instanceof $p.Record) {
              return new Ok(
                [
                  new $p.Exp(
                    new $e.Record($List$Empty$const, Option$None$const),
                  ),
                  zoom,
                ],
              );
            } else {
              let original = $2.original;
              return new Ok([new $p.Exp(original), zoom]);
            }
          } else {
            let for$ = focus.for;
            let pre = $1.tail;
            let l = $1.head[0];
            let v = $1.head[1];
            return new Ok(
              [new $p.Label(l, v, pre, $List$Empty$const, for$), zoom],
            );
          }
        } else {
          let pre = focus.pre;
          let for$ = focus.for;
          let post = $.tail;
          let l = $.head[0];
          let v = $.head[1];
          return new Ok([new $p.Label(l, v, pre, post, for$), zoom]);
        }
      } else if (focus instanceof $p.Match) {
        let $ = focus.post;
        if ($ instanceof $Empty) {
          let $1 = focus.pre;
          if ($1 instanceof $Empty) {
            return $p.step(zip);
          } else {
            let zoom$1 = zoom;
            let top = focus.top;
            let otherwise = focus.otherwise;
            let pre = $1.tail;
            let label = $1.head[0];
            let branch = $1.head[1];
            return new Ok(
              [
                new $p.Match(
                  top,
                  label,
                  branch,
                  pre,
                  $List$Empty$const,
                  otherwise,
                ),
                zoom$1,
              ],
            );
          }
        } else {
          let zoom$1 = zoom;
          let top = focus.top;
          let pre = focus.pre;
          let otherwise = focus.otherwise;
          let post = $.tail;
          let label = $.head[0];
          let branch = $.head[1];
          return new Ok(
            [new $p.Match(top, label, branch, pre, post, otherwise), zoom$1],
          );
        }
      } else {
        return $p.step(zip);
      }
    } else if (focus instanceof $p.Exp) {
      let $ = zoom.head;
      if ($ instanceof $p.CallArg) {
        let $1 = $.post;
        if ($1 instanceof $Empty) {
          let $2 = $.pre;
          if ($2 instanceof $Empty) {
            let $3 = focus[0];
            if ($3 instanceof $e.Vacant) {
              let zoom$1 = zoom.tail;
              let f = $.func;
              return new Ok(
                [
                  new $p.Exp(
                    new $e.Call(
                      f,
                      listPrepend($e.Expression$Vacant$const, $List$Empty$const),
                    ),
                  ),
                  zoom$1,
                ],
              );
            } else {
              let x = $3;
              if (!(x instanceof $e.Vacant)) {
                return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
              } else {
                return $p.step(zip);
              }
            }
          } else {
            let $3 = focus[0];
            if ($3 instanceof $e.Vacant) {
              let zoom$1 = zoom.tail;
              let f = $.func;
              let next = $2.head;
              let pre = $2.tail;
              return new Ok(
                [
                  new $p.Exp(next),
                  listPrepend(new $p.CallArg(f, pre, $List$Empty$const), zoom$1),
                ],
              );
            } else {
              let x = $3;
              if (!(x instanceof $e.Vacant)) {
                return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
              } else {
                return $p.step(zip);
              }
            }
          }
        } else {
          let $2 = focus[0];
          if ($2 instanceof $e.Vacant) {
            let zoom$1 = zoom.tail;
            let f = $.func;
            let pre = $.pre;
            let next = $1.head;
            let post = $1.tail;
            return new Ok(
              [
                new $p.Exp(next),
                listPrepend(new $p.CallArg(f, pre, post), zoom$1),
              ],
            );
          } else {
            let x = $2;
            if (!(x instanceof $e.Vacant)) {
              return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
            } else {
              return $p.step(zip);
            }
          }
        }
      } else if ($ instanceof $p.Body) {
        let x = focus[0];
        if (!(x instanceof $e.Vacant)) {
          return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
        } else {
          let $1 = zoom.tail;
          if ($1 instanceof $Empty) {
            return $p.step(zip);
          } else {
            let $2 = $1.head;
            if ($2 instanceof $p.CaseMatch && focus[0] instanceof $e.Vacant) {
              let args = $.args;
              let zoom$1 = $1.tail;
              let top = $2.top;
              let label = $2.label;
              let pre = $2.pre;
              let post = $2.post;
              let otherwise = $2.otherwise;
              let branch = new $e.Function(args, $e.Expression$Vacant$const);
              loop$zip = [
                new $p.Match(top, label, branch, pre, post, otherwise),
                zoom$1,
              ];
            } else {
              return $p.step(zip);
            }
          }
        }
      } else if ($ instanceof $p.ListItem) {
        let $1 = $.post;
        if ($1 instanceof $Empty) {
          let $2 = $.pre;
          if ($2 instanceof $Empty) {
            let $3 = $.tail;
            if ($3 instanceof Some) {
              let $4 = focus[0];
              if ($4 instanceof $e.Vacant) {
                let zoom$1 = zoom.tail;
                let tail = $3[0];
                return new Ok([new $p.Exp(tail), zoom$1]);
              } else {
                let x = $4;
                if (!(x instanceof $e.Vacant)) {
                  return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
                } else {
                  return $p.step(zip);
                }
              }
            } else {
              let $4 = focus[0];
              if ($4 instanceof $e.Vacant) {
                let zoom$1 = zoom.tail;
                return new Ok(
                  [
                    new $p.Exp(
                      new $e.List($List$Empty$const, Option$None$const),
                    ),
                    zoom$1,
                  ],
                );
              } else {
                let x = $4;
                if (!(x instanceof $e.Vacant)) {
                  return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
                } else {
                  return $p.step(zip);
                }
              }
            }
          } else {
            let $3 = focus[0];
            if ($3 instanceof $e.Vacant) {
              let zoom$1 = zoom.tail;
              let tail = $.tail;
              let next = $2.head;
              let pre = $2.tail;
              return new Ok(
                [
                  new $p.Exp(next),
                  listPrepend(
                    new $p.ListItem(pre, $List$Empty$const, tail),
                    zoom$1,
                  ),
                ],
              );
            } else {
              let x = $3;
              if (!(x instanceof $e.Vacant)) {
                return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
              } else {
                return $p.step(zip);
              }
            }
          }
        } else {
          let $2 = focus[0];
          if ($2 instanceof $e.Vacant) {
            let zoom$1 = zoom.tail;
            let pre = $.pre;
            let tail = $.tail;
            let next = $1.head;
            let post = $1.tail;
            return new Ok(
              [
                new $p.Exp(next),
                listPrepend(new $p.ListItem(pre, post, tail), zoom$1),
              ],
            );
          } else {
            let x = $2;
            if (!(x instanceof $e.Vacant)) {
              return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
            } else {
              return $p.step(zip);
            }
          }
        }
      } else if ($ instanceof $p.ListTail) {
        let $1 = focus[0];
        if ($1 instanceof $e.Vacant) {
          let zoom$1 = zoom.tail;
          let pre = $.items;
          if (pre instanceof $Empty) {
            return new Ok(
              [
                new $p.Exp(new $e.List($List$Empty$const, Option$None$const)),
                zoom$1,
              ],
            );
          } else {
            let exp = pre.head;
            let pre$1 = pre.tail;
            return new Ok(
              [
                new $p.Exp(exp),
                listPrepend(
                  new $p.ListItem(pre$1, $List$Empty$const, Option$None$const),
                  zoom$1,
                ),
              ],
            );
          }
        } else {
          let x = $1;
          if (!(x instanceof $e.Vacant)) {
            return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
          } else {
            return $p.step(zip);
          }
        }
      } else if ($ instanceof $p.RecordValue) {
        let x = focus[0];
        if (!(x instanceof $e.Vacant)) {
          return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
        } else {
          let $1 = $.post;
          if ($1 instanceof $Empty) {
            let $2 = $.pre;
            if ($2 instanceof $Empty) {
              let $3 = $.for;
              if ($3 instanceof $p.Record) {
                if (focus[0] instanceof $e.Vacant) {
                  let zoom$1 = zoom.tail;
                  return new Ok(
                    [
                      new $p.Exp(
                        new $e.Record($List$Empty$const, Option$None$const),
                      ),
                      zoom$1,
                    ],
                  );
                } else {
                  return $p.step(zip);
                }
              } else if (focus[0] instanceof $e.Vacant) {
                let zoom$1 = zoom.tail;
                let original = $3.original;
                return new Ok([new $p.Exp(original), zoom$1]);
              } else {
                return $p.step(zip);
              }
            } else if (focus[0] instanceof $e.Vacant) {
              let zoom$1 = zoom.tail;
              let for$ = $.for;
              let pre = $2.tail;
              let l = $2.head[0];
              let v = $2.head[1];
              return new Ok(
                [
                  new $p.Exp(v),
                  listPrepend(
                    new $p.RecordValue(l, pre, $List$Empty$const, for$),
                    zoom$1,
                  ),
                ],
              );
            } else {
              return $p.step(zip);
            }
          } else if (focus[0] instanceof $e.Vacant) {
            let zoom$1 = zoom.tail;
            let pre = $.pre;
            let for$ = $.for;
            let post = $1.tail;
            let l = $1.head[0];
            let v = $1.head[1];
            return new Ok([new $p.Label(l, v, pre, post, for$), zoom$1]);
          } else {
            return $p.step(zip);
          }
        }
      } else if ($ instanceof $p.CaseTail) {
        let $1 = focus[0];
        if ($1 instanceof $e.Vacant) {
          let zoom$1 = zoom.tail;
          let top = $.top;
          let branches = $.branches;
          let $2 = $list.reverse(branches);
          if ($2 instanceof $Empty) {
            return new Ok([new $p.Exp(top), zoom$1]);
          } else {
            let pre = $2.tail;
            let label = $2.head[0];
            let branch = $2.head[1];
            let focus$1 = new $p.Match(
              top,
              label,
              branch,
              pre,
              $List$Empty$const,
              Option$None$const,
            );
            return new Ok([focus$1, zoom$1]);
          }
        } else {
          let x = $1;
          if (!(x instanceof $e.Vacant)) {
            return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
          } else {
            return $p.step(zip);
          }
        }
      } else {
        let x = focus[0];
        if (!(x instanceof $e.Vacant)) {
          return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom]);
        } else {
          return $p.step(zip);
        }
      }
    } else if (focus instanceof $p.Assign) {
      let $ = focus.post;
      if ($ instanceof $Empty) {
        let $1 = focus.pre;
        if ($1 instanceof $Empty) {
          let $2 = focus.focus;
          if ($2 instanceof $p.AssignStatement) {
            let zoom$1 = zoom;
            let then$ = focus.tail;
            return new Ok([new $p.Exp(then$), zoom$1]);
          } else if ($2 instanceof $p.AssignField) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignPattern(new $e.Bind("_")),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignField(l, x, pre_p, $List$Empty$const),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let value = focus.value;
              let pre = $1;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignField(l, x, pre_p, post_p),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else if ($2 instanceof $p.AssignBind) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignPattern(new $e.Bind("_")),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let value = focus.value;
              let pre = $1;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignBind(l, x, pre_p, post_p),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            return $p.step(zip);
          }
        } else {
          let $2 = focus.focus;
          if ($2 instanceof $p.AssignStatement) {
            let zoom$1 = zoom;
            let then$ = focus.tail;
            let pre = $1.tail;
            let pattern = $1.head[0];
            let value = $1.head[1];
            return new Ok(
              [
                new $p.Assign(
                  new $p.AssignStatement(pattern),
                  value,
                  pre,
                  $List$Empty$const,
                  then$,
                ),
                zoom$1,
              ],
            );
          } else if ($2 instanceof $p.AssignField) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignPattern(new $e.Bind("_")),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignField(l, x, pre_p, $List$Empty$const),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let value = focus.value;
              let pre = $1;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignField(l, x, pre_p, post_p),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else if ($2 instanceof $p.AssignBind) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignPattern(new $e.Bind("_")),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              } else {
                let value = focus.value;
                let pre = $1;
                let post = $;
                let then$ = focus.tail;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.Assign(
                      new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                      value,
                      pre,
                      post,
                      then$,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let value = focus.value;
              let pre = $1;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignBind(l, x, pre_p, post_p),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            return $p.step(zip);
          }
        }
      } else {
        let $1 = focus.focus;
        if ($1 instanceof $p.AssignStatement) {
          let zoom$1 = zoom;
          let pre = focus.pre;
          let then$ = focus.tail;
          let post = $.tail;
          let pattern = $.head[0];
          let value = $.head[1];
          return new Ok(
            [
              new $p.Assign(
                new $p.AssignStatement(pattern),
                value,
                pre,
                post,
                then$,
              ),
              zoom$1,
            ],
          );
        } else if ($1 instanceof $p.AssignField) {
          let $2 = $1.post;
          if ($2 instanceof $Empty) {
            let $3 = $1.pre;
            if ($3 instanceof $Empty) {
              let value = focus.value;
              let pre = focus.pre;
              let post = $;
              let then$ = focus.tail;
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignPattern(new $e.Bind("_")),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            } else {
              let value = focus.value;
              let pre = focus.pre;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignField(l, x, pre_p, $List$Empty$const),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            let value = focus.value;
            let pre = focus.pre;
            let post = $;
            let then$ = focus.tail;
            let pre_p = $1.pre;
            let post_p = $2.tail;
            let l = $2.head[0];
            let x = $2.head[1];
            return new Ok(
              [
                new $p.Assign(
                  new $p.AssignField(l, x, pre_p, post_p),
                  value,
                  pre,
                  post,
                  then$,
                ),
                zoom,
              ],
            );
          }
        } else if ($1 instanceof $p.AssignBind) {
          let $2 = $1.post;
          if ($2 instanceof $Empty) {
            let $3 = $1.pre;
            if ($3 instanceof $Empty) {
              let value = focus.value;
              let pre = focus.pre;
              let post = $;
              let then$ = focus.tail;
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignPattern(new $e.Bind("_")),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            } else {
              let value = focus.value;
              let pre = focus.pre;
              let post = $;
              let then$ = focus.tail;
              let pre_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.Assign(
                    new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                    value,
                    pre,
                    post,
                    then$,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            let value = focus.value;
            let pre = focus.pre;
            let post = $;
            let then$ = focus.tail;
            let pre_p = $1.pre;
            let post_p = $2.tail;
            let l = $2.head[0];
            let x = $2.head[1];
            return new Ok(
              [
                new $p.Assign(
                  new $p.AssignBind(l, x, pre_p, post_p),
                  value,
                  pre,
                  post,
                  then$,
                ),
                zoom,
              ],
            );
          }
        } else {
          return $p.step(zip);
        }
      }
    } else if (focus instanceof $p.FnParam) {
      let $ = focus.post;
      if ($ instanceof $Empty) {
        let $1 = focus.pre;
        if ($1 instanceof $Empty) {
          let $2 = focus.pattern;
          if ($2 instanceof $p.AssignField) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let pre = $1;
                let post = $;
                let body = focus.body;
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignPattern(new $e.Bind("_")),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignField(l, x, pre_p, $List$Empty$const),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let pre = $1;
              let post = $;
              let body = focus.body;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignField(l, x, pre_p, post_p),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else if ($2 instanceof $p.AssignBind) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let pre = $1;
                let post = $;
                let body = focus.body;
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignPattern(new $e.Bind("_")),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let pre = $1;
              let post = $;
              let body = focus.body;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignBind(l, x, pre_p, post_p),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            return $p.step(zip);
          }
        } else {
          let $2 = focus.pattern;
          if ($2 instanceof $p.AssignPattern) {
            let body = focus.body;
            let pattern = $1.head;
            let pre = $1.tail;
            return new Ok(
              [
                new $p.FnParam(
                  new $p.AssignPattern(pattern),
                  pre,
                  $List$Empty$const,
                  body,
                ),
                zoom,
              ],
            );
          } else if ($2 instanceof $p.AssignField) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let pre = $1;
                let post = $;
                let body = focus.body;
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignPattern(new $e.Bind("_")),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignField(l, x, pre_p, $List$Empty$const),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let pre = $1;
              let post = $;
              let body = focus.body;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignField(l, x, pre_p, post_p),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else if ($2 instanceof $p.AssignBind) {
            let $3 = $2.post;
            if ($3 instanceof $Empty) {
              let $4 = $2.pre;
              if ($4 instanceof $Empty) {
                let pre = $1;
                let post = $;
                let body = focus.body;
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignPattern(new $e.Bind("_")),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              } else {
                let pre = $1;
                let post = $;
                let body = focus.body;
                let pre_p = $4.tail;
                let l = $4.head[0];
                let x = $4.head[1];
                return new Ok(
                  [
                    new $p.FnParam(
                      new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                      pre,
                      post,
                      body,
                    ),
                    zoom,
                  ],
                );
              }
            } else {
              let pre = $1;
              let post = $;
              let body = focus.body;
              let pre_p = $2.pre;
              let post_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignBind(l, x, pre_p, post_p),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            return $p.step(zip);
          }
        }
      } else {
        let $1 = focus.pattern;
        if ($1 instanceof $p.AssignPattern) {
          let pre = focus.pre;
          let body = focus.body;
          let pattern = $.head;
          let post = $.tail;
          return new Ok(
            [
              new $p.FnParam(new $p.AssignPattern(pattern), pre, post, body),
              zoom,
            ],
          );
        } else if ($1 instanceof $p.AssignField) {
          let $2 = $1.post;
          if ($2 instanceof $Empty) {
            let $3 = $1.pre;
            if ($3 instanceof $Empty) {
              let pre = focus.pre;
              let post = $;
              let body = focus.body;
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignPattern(new $e.Bind("_")),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            } else {
              let pre = focus.pre;
              let post = $;
              let body = focus.body;
              let pre_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignField(l, x, pre_p, $List$Empty$const),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            let pre = focus.pre;
            let post = $;
            let body = focus.body;
            let pre_p = $1.pre;
            let post_p = $2.tail;
            let l = $2.head[0];
            let x = $2.head[1];
            return new Ok(
              [
                new $p.FnParam(
                  new $p.AssignField(l, x, pre_p, post_p),
                  pre,
                  post,
                  body,
                ),
                zoom,
              ],
            );
          }
        } else if ($1 instanceof $p.AssignBind) {
          let $2 = $1.post;
          if ($2 instanceof $Empty) {
            let $3 = $1.pre;
            if ($3 instanceof $Empty) {
              let pre = focus.pre;
              let post = $;
              let body = focus.body;
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignPattern(new $e.Bind("_")),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            } else {
              let pre = focus.pre;
              let post = $;
              let body = focus.body;
              let pre_p = $3.tail;
              let l = $3.head[0];
              let x = $3.head[1];
              return new Ok(
                [
                  new $p.FnParam(
                    new $p.AssignBind(l, x, pre_p, $List$Empty$const),
                    pre,
                    post,
                    body,
                  ),
                  zoom,
                ],
              );
            }
          } else {
            let pre = focus.pre;
            let post = $;
            let body = focus.body;
            let pre_p = $1.pre;
            let post_p = $2.tail;
            let l = $2.head[0];
            let x = $2.head[1];
            return new Ok(
              [
                new $p.FnParam(
                  new $p.AssignBind(l, x, pre_p, post_p),
                  pre,
                  post,
                  body,
                ),
                zoom,
              ],
            );
          }
        } else {
          return $p.step(zip);
        }
      }
    } else if (focus instanceof $p.Label) {
      let $ = focus.post;
      if ($ instanceof $Empty) {
        let $1 = focus.pre;
        if ($1 instanceof $Empty) {
          let $2 = focus.for;
          if ($2 instanceof $p.Record) {
            return new Ok(
              [
                new $p.Exp(new $e.Record($List$Empty$const, Option$None$const)),
                zoom,
              ],
            );
          } else {
            let original = $2.original;
            return new Ok([new $p.Exp(original), zoom]);
          }
        } else {
          let for$ = focus.for;
          let pre = $1.tail;
          let l = $1.head[0];
          let v = $1.head[1];
          return new Ok(
            [new $p.Label(l, v, pre, $List$Empty$const, for$), zoom],
          );
        }
      } else {
        let pre = focus.pre;
        let for$ = focus.for;
        let post = $.tail;
        let l = $.head[0];
        let v = $.head[1];
        return new Ok([new $p.Label(l, v, pre, post, for$), zoom]);
      }
    } else if (focus instanceof $p.Match) {
      let $ = focus.post;
      if ($ instanceof $Empty) {
        let $1 = focus.pre;
        if ($1 instanceof $Empty) {
          return $p.step(zip);
        } else {
          let zoom$1 = zoom;
          let top = focus.top;
          let otherwise = focus.otherwise;
          let pre = $1.tail;
          let label = $1.head[0];
          let branch = $1.head[1];
          return new Ok(
            [
              new $p.Match(
                top,
                label,
                branch,
                pre,
                $List$Empty$const,
                otherwise,
              ),
              zoom$1,
            ],
          );
        }
      } else {
        let zoom$1 = zoom;
        let top = focus.top;
        let pre = focus.pre;
        let otherwise = focus.otherwise;
        let post = $.tail;
        let label = $.head[0];
        let branch = $.head[1];
        return new Ok(
          [new $p.Match(top, label, branch, pre, post, otherwise), zoom$1],
        );
      }
    } else {
      return $p.step(zip);
    }
  }
}

export function assign(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (zoom instanceof $Empty) {
    if (focus instanceof $p.Exp) {
      let $ = focus[0];
      if ($ instanceof $e.Vacant) {
        let value = $;
        return new Ok(
          (pattern) => {
            let zoom$1 = listPrepend(
              new $p.BlockValue(
                pattern,
                $List$Empty$const,
                $List$Empty$const,
                value,
              ),
              zoom,
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        );
      } else {
        let value = $;
        return new Ok(
          (pattern) => {
            let zoom$1 = listPrepend(
              new $p.BlockTail(listPrepend([pattern, value], $List$Empty$const)),
              zoom,
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        );
      }
    } else {
      return new Error(undefined);
    }
  } else if (focus instanceof $p.Exp) {
    let $ = zoom.head;
    if ($ instanceof $p.BlockTail) {
      let $1 = focus[0];
      if ($1 instanceof $e.Vacant) {
        let zoom$1 = zoom.tail;
        let assigns = $.assignments;
        return new Ok(
          (pattern) => {
            let zoom$2 = listPrepend(
              new $p.BlockValue(
                pattern,
                $list.reverse(assigns),
                $List$Empty$const,
                $e.Expression$Vacant$const,
              ),
              zoom$1,
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$2];
          },
        );
      } else {
        let zoom$1 = zoom.tail;
        let value = $1;
        let assigns = $.assignments;
        return new Ok(
          (pattern) => {
            let assigns$1 = $list.append(
              assigns,
              listPrepend([pattern, value], $List$Empty$const),
            );
            let zoom$2 = listPrepend(new $p.BlockTail(assigns$1), zoom$1);
            return [new $p.Exp($e.Expression$Vacant$const), zoom$2];
          },
        );
      }
    } else {
      let $1 = focus[0];
      if ($1 instanceof $e.Vacant) {
        let value = $1;
        return new Ok(
          (pattern) => {
            let zoom$1 = listPrepend(
              new $p.BlockValue(
                pattern,
                $List$Empty$const,
                $List$Empty$const,
                value,
              ),
              zoom,
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        );
      } else {
        let value = $1;
        return new Ok(
          (pattern) => {
            let zoom$1 = listPrepend(
              new $p.BlockTail(listPrepend([pattern, value], $List$Empty$const)),
              zoom,
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        );
      }
    }
  } else {
    return new Error(undefined);
  }
}

export function assign_before(zip) {
  let $ = zip[0];
  if ($ instanceof $p.Exp) {
    let $1 = zip[1];
    if ($1 instanceof $Empty) {
      let then$ = $[0];
      let build = (new$) => {
        return [
          new $p.Exp($e.Expression$Vacant$const),
          listPrepend(
            new $p.BlockValue(new$, $List$Empty$const, $List$Empty$const, then$),
            $List$Empty$const,
          ),
        ];
      };
      return new Ok(build);
    } else {
      let $2 = $1.head;
      if ($2 instanceof $p.BlockTail) {
        let then$ = $[0];
        let rest = $1.tail;
        let lets = $2.assignments;
        let build = (new$) => {
          let zoom = listPrepend(
            new $p.BlockValue(
              new$,
              $list.reverse(lets),
              $List$Empty$const,
              then$,
            ),
            rest,
          );
          return [new $p.Exp($e.Expression$Vacant$const), zoom];
        };
        return new Ok(build);
      } else {
        return try$($p.step(zip), (zip) => { return assign_before(zip); });
      }
    }
  } else if ($ instanceof $p.Assign) {
    let $1 = $.focus;
    if ($1 instanceof $p.AssignStatement) {
      let rest = zip[1];
      let value = $.value;
      let pre = $.pre;
      let post = $.post;
      let then$ = $.tail;
      let pattern = $1[0];
      let post$1 = listPrepend([pattern, value], post);
      let build = (new$) => {
        let details = new $p.AssignStatement(new$);
        return [
          new $p.Assign(details, $e.Expression$Vacant$const, pre, post$1, then$),
          rest,
        ];
      };
      return new Ok(build);
    } else {
      return try$($p.step(zip), (zip) => { return assign_before(zip); });
    }
  } else {
    return try$($p.step(zip), (zip) => { return assign_before(zip); });
  }
}

export function variable(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    return new Ok((x) => { return [new $p.Exp(new $e.Variable(x)), zoom]; });
  } else {
    return new Error(undefined);
  }
}

export function function$(source) {
  let $ = source[0];
  if ($ instanceof $p.Exp) {
    let $1 = $[0];
    if ($1 instanceof $e.Function) {
      let zoom = source[1];
      let args = $1[0];
      let body = $1[1];
      return new Ok(
        (new$) => {
          return [
            new $p.Exp(
              new $e.Function(listPrepend(new $e.Bind(new$), args), body),
            ),
            zoom,
          ];
        },
      );
    } else {
      let $2 = source[1];
      if ($2 instanceof $Empty) {
        let zoom = $2;
        let body = $1;
        return new Ok(
          (new$) => {
            return [
              new $p.Exp(body),
              listPrepend(
                new $p.Body(listPrepend(new $e.Bind(new$), $List$Empty$const)),
                zoom,
              ),
            ];
          },
        );
      } else {
        let $3 = $2.head;
        if ($3 instanceof $p.Body) {
          let body = $1;
          let rest = $2.tail;
          let args = $3.args;
          return new Ok(
            (new$) => {
              let args$1 = $list.append(
                args,
                listPrepend(new $e.Bind(new$), $List$Empty$const),
              );
              return [new $p.Exp(body), listPrepend(new $p.Body(args$1), rest)];
            },
          );
        } else {
          let zoom = $2;
          let body = $1;
          return new Ok(
            (new$) => {
              return [
                new $p.Exp(body),
                listPrepend(
                  new $p.Body(listPrepend(new $e.Bind(new$), $List$Empty$const)),
                  zoom,
                ),
              ];
            },
          );
        }
      }
    }
  } else {
    return new Error(undefined);
  }
}

export function call(zip) {
  let $ = zip[0];
  if ($ instanceof $p.Exp) {
    let $1 = $[0];
    if ($1 instanceof $e.Call) {
      let rest = zip[1];
      let f = $1[0];
      let args = $1[1];
      return new Ok(
        [
          new $p.Exp($e.Expression$Vacant$const),
          listPrepend(
            new $p.CallArg(f, $list.reverse(args), $List$Empty$const),
            rest,
          ),
        ],
      );
    } else {
      let $2 = zip[1];
      if ($2 instanceof $Empty) {
        let rest = $2;
        let f = $1;
        return new Ok(
          [
            new $p.Exp($e.Expression$Vacant$const),
            listPrepend(
              new $p.CallArg(f, $List$Empty$const, $List$Empty$const),
              rest,
            ),
          ],
        );
      } else {
        let $3 = $2.head;
        if ($3 instanceof $p.CallFn) {
          let f = $1;
          let rest = $2.tail;
          let args = $3.args;
          return new Ok(
            [
              new $p.Exp($e.Expression$Vacant$const),
              listPrepend(new $p.CallArg(f, $List$Empty$const, args), rest),
            ],
          );
        } else {
          let rest = $2;
          let f = $1;
          return new Ok(
            [
              new $p.Exp($e.Expression$Vacant$const),
              listPrepend(
                new $p.CallArg(f, $List$Empty$const, $List$Empty$const),
                rest,
              ),
            ],
          );
        }
      }
    }
  } else {
    return new Error(undefined);
  }
}

export function call_many(zip) {
  let $ = zip[0];
  if ($ instanceof $p.Exp) {
    let rest = zip[1];
    let f = $[0];
    return new Ok(
      (arity) => {
        let post = $list.repeat($e.Expression$Vacant$const, arity - 1);
        return [
          new $p.Exp($e.Expression$Vacant$const),
          listPrepend(new $p.CallArg(f, $List$Empty$const, post), rest),
        ];
      },
    );
  } else {
    return new Error(undefined);
  }
}

export function call_with(zip) {
  let $ = zip[0];
  if ($ instanceof $p.Exp) {
    let rest = zip[1];
    let arg = $[0];
    return new Ok(
      [
        new $p.Exp($e.Expression$Vacant$const),
        listPrepend(new $p.CallFn(listPrepend(arg, $List$Empty$const)), rest),
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function binary(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Binary) {
      let content = $[0];
      return new Ok(
        [
          content,
          (content) => { return [new $p.Exp(new $e.Binary(content)), zoom]; },
        ],
      );
    } else {
      return new Ok(
        [
          toBitArray([]),
          (content) => { return [new $p.Exp(new $e.Binary(content)), zoom]; },
        ],
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function string(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.String) {
      let content = $[0];
      return new Ok(
        [
          content,
          (content) => { return [new $p.Exp(new $e.String(content)), zoom]; },
        ],
      );
    } else {
      return new Ok(
        [
          "",
          (content) => { return [new $p.Exp(new $e.String(content)), zoom]; },
        ],
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function integer(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Integer) {
      let content = $[0];
      return new Ok(
        [
          content,
          (content) => { return [new $p.Exp(new $e.Integer(content)), zoom]; },
        ],
      );
    } else {
      return new Ok(
        [
          0,
          (content) => { return [new $p.Exp(new $e.Integer(content)), zoom]; },
        ],
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function extend(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.List) {
      let items = $[0];
      let tail = $[1];
      return new Ok(
        new NoString(
          [
            new $p.Exp($e.Expression$Vacant$const),
            listPrepend(new $p.ListItem($List$Empty$const, items, tail), zoom),
          ],
        ),
      );
    } else if ($ instanceof $e.Record) {
      if (zoom instanceof $Empty) {
        let fields = $[0];
        let original = $[1];
        return new Ok(
          new NeedString(
            (new$) => {
              let _block;
              if (original instanceof Some) {
                let original$1 = original[0];
                _block = new $p.Overwrite(original$1);
              } else {
                _block = $p.WithLabel$Record$const;
              }
              let for$ = _block;
              return [
                new $p.Exp($e.Expression$Vacant$const),
                listPrepend(
                  new $p.RecordValue(new$, $List$Empty$const, fields, for$),
                  zoom,
                ),
              ];
            },
          ),
        );
      } else {
        let $1 = zoom.head;
        if ($1 instanceof $p.ListItem) {
          let exp = $;
          let rest = zoom.tail;
          let pre = $1.pre;
          let post = $1.post;
          let tail = $1.tail;
          return new Ok(
            new NoString(
              [
                new $p.Exp($e.Expression$Vacant$const),
                listPrepend(
                  new $p.ListItem(listPrepend(exp, pre), post, tail),
                  rest,
                ),
              ],
            ),
          );
        } else {
          let fields = $[0];
          let original = $[1];
          return new Ok(
            new NeedString(
              (new$) => {
                let _block;
                if (original instanceof Some) {
                  let original$1 = original[0];
                  _block = new $p.Overwrite(original$1);
                } else {
                  _block = $p.WithLabel$Record$const;
                }
                let for$ = _block;
                return [
                  new $p.Exp($e.Expression$Vacant$const),
                  listPrepend(
                    new $p.RecordValue(new$, $List$Empty$const, fields, for$),
                    zoom,
                  ),
                ];
              },
            ),
          );
        }
      }
    } else if (zoom instanceof $Empty) {
      return new Error(undefined);
    } else {
      let $1 = zoom.head;
      if ($1 instanceof $p.ListItem) {
        let exp = $;
        let rest = zoom.tail;
        let pre = $1.pre;
        let post = $1.post;
        let tail = $1.tail;
        return new Ok(
          new NoString(
            [
              new $p.Exp($e.Expression$Vacant$const),
              listPrepend(
                new $p.ListItem(listPrepend(exp, pre), post, tail),
                rest,
              ),
            ],
          ),
        );
      } else {
        return new Error(undefined);
      }
    }
  } else if (focus instanceof $p.FnParam) {
    let $ = focus.pattern;
    if ($ instanceof $p.AssignPattern) {
      let $1 = $[0];
      if ($1 instanceof $e.Destructure) {
        let pre = focus.pre;
        let post = focus.post;
        let body = focus.body;
        let fields = $1[0];
        return new Ok(
          new NeedString(
            (new$) => {
              return [
                new $p.FnParam(
                  new $p.AssignBind(
                    new$,
                    new$,
                    $List$Empty$const,
                    $non_empty_list.to_list(fields),
                  ),
                  pre,
                  post,
                  body,
                ),
                zoom,
              ];
            },
          ),
        );
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

/**
 * spread list works from inside the list
 */
export function make_extensible(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (zoom instanceof $Empty) {
    if (focus instanceof $p.Match && focus.otherwise instanceof None) {
      let zoom$1 = zoom;
      let top = focus.top;
      let label = focus.label;
      let branch = focus.branch;
      let pre = focus.pre;
      let post = focus.post;
      let matches = $listx.gather_around(pre, [label, branch], post);
      let zoom$2 = listPrepend(new $p.CaseTail(top, matches), zoom$1);
      return new Ok(
        [
          new $p.Exp($e.Expression$Vacant$const),
          listPrepend(
            new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
            zoom$2,
          ),
        ],
      );
    } else {
      return new Error(undefined);
    }
  } else if (focus instanceof $p.Exp) {
    let $ = zoom.head;
    if ($ instanceof $p.Body) {
      let $1 = zoom.tail;
      if ($1 instanceof $Empty) {
        return new Error(undefined);
      } else {
        let $2 = $1.head;
        if ($2 instanceof $p.CaseMatch && $2.otherwise instanceof None) {
          let body = focus[0];
          let args = $.args;
          let rest = $1.tail;
          let top = $2.top;
          let label = $2.label;
          let pre = $2.pre;
          let post = $2.post;
          let matches = $listx.gather_around(
            pre,
            [label, new $e.Function(args, body)],
            post,
          );
          let zoom$1 = listPrepend(new $p.CaseTail(top, matches), rest);
          return new Ok(
            [
              new $p.Exp($e.Expression$Vacant$const),
              listPrepend(
                new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
                zoom$1,
              ),
            ],
          );
        } else {
          return new Error(undefined);
        }
      }
    } else if ($ instanceof $p.ListItem && $.tail instanceof None) {
      let rest = zoom.tail;
      let exp = focus[0];
      let pre = $.pre;
      let post = $.post;
      let items = $listx.gather_around(pre, exp, post);
      return new Ok(
        [
          new $p.Exp($e.Expression$Vacant$const),
          listPrepend(new $p.ListTail($list.reverse(items)), rest),
        ],
      );
    } else {
      return new Error(undefined);
    }
  } else if (focus instanceof $p.FnParam) {
    let $ = zoom.head;
    if ($ instanceof $p.CaseMatch && $.otherwise instanceof None) {
      let rest = zoom.tail;
      let pattern = focus.pattern;
      let fn_pre = focus.pre;
      let fn_post = focus.post;
      let body = focus.body;
      let top = $.top;
      let label = $.label;
      let pre = $.pre;
      let post = $.post;
      let args = $listx.gather_around(
        fn_pre,
        $p.assigned_pattern(pattern),
        fn_post,
      );
      let matches = $listx.gather_around(
        pre,
        [label, new $e.Function(args, body)],
        post,
      );
      let zoom$1 = listPrepend(new $p.CaseTail(top, matches), rest);
      return new Ok(
        [
          new $p.Exp($e.Expression$Vacant$const),
          listPrepend(
            new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
            zoom$1,
          ),
        ],
      );
    } else {
      return new Error(undefined);
    }
  } else if (focus instanceof $p.Match && focus.otherwise instanceof None) {
    let zoom$1 = zoom;
    let top = focus.top;
    let label = focus.label;
    let branch = focus.branch;
    let pre = focus.pre;
    let post = focus.post;
    let matches = $listx.gather_around(pre, [label, branch], post);
    let zoom$2 = listPrepend(new $p.CaseTail(top, matches), zoom$1);
    return new Ok(
      [
        new $p.Exp($e.Expression$Vacant$const),
        listPrepend(
          new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
          zoom$2,
        ),
      ],
    );
  } else {
    return new Error(undefined);
  }
}

/**
 * toggle spread works if you have highlighted the list
 */
export function toggle_spread(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.List) {
      if ($[1] instanceof Some) {
        let items = $[0];
        return new Ok([new $p.Exp(new $e.List(items, Option$None$const)), zoom]);
      } else {
        let items = $[0];
        return new Ok(
          [
            new $p.Exp(new $e.List(items, new Some($e.Expression$Vacant$const))),
            zoom,
          ],
        );
      }
    } else if ($ instanceof $e.Record) {
      if ($[1] instanceof Some) {
        let fields = $[0];
        return new Ok(
          [new $p.Exp(new $e.Record(fields, Option$None$const)), zoom],
        );
      } else {
        let fields = $[0];
        return new Ok(
          [
            new $p.Exp(
              new $e.Record(fields, new Some($e.Expression$Vacant$const)),
            ),
            zoom,
          ],
        );
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

export function toggle_otherwise(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Case) {
      if ($.otherwise instanceof Some) {
        let top = $.top;
        let branches = $.matches;
        return new Ok(
          [new $p.Exp(new $e.Case(top, branches, Option$None$const)), zoom],
        );
      } else {
        let top = $.top;
        let branches = $.matches;
        return new Ok(
          [
            new $p.Exp(
              new $e.Case(
                top,
                branches,
                new Some(
                  new $e.Function(
                    listPrepend(new $e.Bind("_"), $List$Empty$const),
                    $e.Expression$Vacant$const,
                  ),
                ),
              ),
            ),
            zoom,
          ],
        );
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

export function record(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let inner = focus[0];
    return new Ok(
      (labels) => {
        if (labels instanceof $Empty) {
          return [
            new $p.Exp(new $e.Record($List$Empty$const, Option$None$const)),
            zoom,
          ];
        } else {
          let first = labels.head;
          let rest = labels.tail;
          return [
            new $p.Exp(inner),
            listPrepend(
              new $p.RecordValue(
                first,
                $List$Empty$const,
                $list.map(
                  rest,
                  (label) => { return [label, $e.Expression$Vacant$const]; },
                ),
                $p.WithLabel$Record$const,
              ),
              zoom,
            ),
          ];
        }
      },
    );
  } else {
    return new Error(undefined);
  }
}

export function select(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Vacant) {
      return new Ok(
        (new$) => {
          return [
            new $p.Exp(
              new $e.Function(
                listPrepend(new $e.Bind("$"), $List$Empty$const),
                new $e.Select(new $e.Variable("$"), new$),
              ),
            ),
            zoom,
          ];
        },
      );
    } else {
      let inner = $;
      return new Ok(
        (new$) => { return [new $p.Exp(new $e.Select(inner, new$)), zoom]; },
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function select_field(projection) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let inner = $[0];
    return new Ok(
      (label) => { return [new $p.Exp(new $e.Select(inner, label)), zoom]; },
    );
  } else {
    return new Error(undefined);
  }
}

export function overwrite(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Vacant) {
      return new Ok(
        (new$) => {
          return [
            new $p.Exp($e.Expression$Vacant$const),
            listPrepend(
              new $p.RecordValue(
                new$,
                $List$Empty$const,
                $List$Empty$const,
                new $p.Overwrite($e.Expression$Vacant$const),
              ),
              zoom,
            ),
          ];
        },
      );
    } else if ($ instanceof $e.Record && $[1] instanceof None) {
      let $1 = $[0];
      if ($1 instanceof $Empty) {
        return new Ok(
          (new$) => {
            return [
              new $p.Exp($e.Expression$Vacant$const),
              listPrepend(
                new $p.RecordValue(
                  new$,
                  $List$Empty$const,
                  $List$Empty$const,
                  new $p.Overwrite($e.Expression$Vacant$const),
                ),
                zoom,
              ),
            ];
          },
        );
      } else {
        let fields = $1;
        return new Ok(
          (_) => {
            return [
              new $p.Exp($e.Expression$Vacant$const),
              listPrepend(new $p.OverwriteTail($list.reverse(fields)), zoom),
            ];
          },
        );
      }
    } else {
      let item = $;
      return new Ok(
        (new$) => {
          return [
            new $p.Exp($e.Expression$Vacant$const),
            listPrepend(
              new $p.RecordValue(
                new$,
                $List$Empty$const,
                $List$Empty$const,
                new $p.Overwrite(item),
              ),
              zoom,
            ),
          ];
        },
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function tag(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Vacant) {
      return new Ok((new$) => { return [new $p.Exp(new $e.Tag(new$)), zoom]; });
    } else {
      let inner = $;
      return new Ok(
        (new$) => {
          return [
            new $p.Exp(new $e.Tag(new$)),
            listPrepend(
              new $p.CallFn(listPrepend(inner, $List$Empty$const)),
              zoom,
            ),
          ];
        },
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function insert_match(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let top = focus[0];
    return new Ok(
      (labels) => {
        if (labels instanceof $Empty) {
          return zip;
        } else {
          let first = labels.head;
          let rest = labels.tail;
          let rest$1 = $list.map(
            rest,
            (label) => {
              return [
                label,
                new $e.Function(
                  listPrepend(new $e.Bind("_"), $List$Empty$const),
                  $e.Expression$Vacant$const,
                ),
              ];
            },
          );
          return [
            new $p.Exp($e.Expression$Vacant$const),
            listPrepend(
              new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  first,
                  $List$Empty$const,
                  rest$1,
                  Option$None$const,
                ),
                zoom,
              ),
            ),
          ];
        }
      },
    );
  } else {
    return new Error(undefined);
  }
}

export function match(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  let new_branch = new $e.Function(
    listPrepend(new $e.Bind("_"), $List$Empty$const),
    $e.Expression$Vacant$const,
  );
  if (focus instanceof $p.Exp) {
    let exp = focus[0];
    return new Ok(
      (new$) => {
        return [
          new $p.Match(
            exp,
            new$,
            new_branch,
            $List$Empty$const,
            $List$Empty$const,
            Option$None$const,
          ),
          zoom,
        ];
      },
    );
  } else if (focus instanceof $p.Match) {
    let top = focus.top;
    let label = focus.label;
    let branch = focus.branch;
    let pre = focus.pre;
    let post = focus.post;
    let otherwise = focus.otherwise;
    return new Ok(
      (new$) => {
        let post$1 = listPrepend([label, branch], post);
        return [
          new $p.Match(top, new$, new_branch, pre, post$1, otherwise),
          zoom,
        ];
      },
    );
  } else {
    return new Error(undefined);
  }
}

export function open_match(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  let new$ = new $e.Function(
    listPrepend(new $e.Bind("_"), $List$Empty$const),
    $e.Expression$Vacant$const,
  );
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Case && $.otherwise instanceof None) {
      let top = $.top;
      let matches = $.matches;
      return new Ok(
        [new $p.Exp(new$), listPrepend(new $p.CaseTail(top, matches), zoom)],
      );
    } else {
      return new Error(undefined);
    }
  } else if (focus instanceof $p.Match && focus.otherwise instanceof None) {
    let top = focus.top;
    let label = focus.label;
    let branch = focus.branch;
    let pre = focus.pre;
    let post = focus.post;
    let matches = $listx.gather_around(pre, [label, branch], post);
    return new Ok(
      [new $p.Exp(new$), listPrepend(new $p.CaseTail(top, matches), zoom)],
    );
  } else {
    return new Error(undefined);
  }
}

export function perform(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let lift = focus[0];
    let rebuild = (label) => {
      let zoom$1 = listPrepend(
        new $p.CallArg(
          new $e.Perform(label),
          $List$Empty$const,
          $List$Empty$const,
        ),
        zoom,
      );
      return [new $p.Exp(lift), zoom$1];
    };
    return new Ok(rebuild);
  } else {
    return new Error(undefined);
  }
}

export function handle(source) {
  let focus = source[0];
  let zoom = source[1];
  if (focus instanceof $p.Exp) {
    let lift = focus[0];
    let rebuild = (label) => {
      let zoom$1 = listPrepend(
        new $p.Body(
          listPrepend(
            new $e.Bind("value"),
            listPrepend(new $e.Bind("resume"), $List$Empty$const),
          ),
        ),
        listPrepend(
          new $p.CallArg(
            new $e.Deep(label),
            $List$Empty$const,
            listPrepend(
              new $e.Function(
                listPrepend(new $e.Bind("_"), $List$Empty$const),
                $e.Expression$Vacant$const,
              ),
              $List$Empty$const,
            ),
          ),
          zoom,
        ),
      );
      return [new $p.Exp(lift), zoom$1];
    };
    return new Ok(rebuild);
  } else {
    return new Error(undefined);
  }
}

export function builtin(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Builtin) {
      let content = $[0];
      return new Ok(
        [
          content,
          (content) => { return [new $p.Exp(new $e.Builtin(content)), zoom]; },
        ],
      );
    } else {
      return new Ok(
        [
          "",
          (content) => { return [new $p.Exp(new $e.Builtin(content)), zoom]; },
        ],
      );
    }
  } else {
    return new Error(undefined);
  }
}

export function insert_reference(projection) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let exp = $[0];
    let _block;
    if (exp instanceof $e.Reference) {
      let $1 = exp[0];
      if ($1 instanceof $ir.Content) {
        let cid = $1.cid;
        _block = $v1.to_string(cid);
      } else {
        _block = "";
      }
    } else {
      _block = "";
    }
    let current = _block;
    return new Ok(
      [
        current,
        (id) => {
          return [new $p.Exp(new $e.Reference(new $ir.Content(id))), zoom];
        },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function insert_release(projection) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let exp = $[0];
    let _block;
    if (exp instanceof $e.Reference) {
      let $1 = exp[0];
      if ($1 instanceof $ir.Pinned) {
        let release = $1.release;
        _block = new Some(release);
      } else {
        _block = Option$None$const;
      }
    } else {
      _block = Option$None$const;
    }
    let current = _block;
    return new Ok(
      [
        current,
        (new$) => {
          return [new $p.Exp(new $e.Reference(new $ir.Pinned(new$))), zoom];
        },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function insert_explicit_reference(projection) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let exp = $[0];
    let _block;
    if (exp instanceof $e.Reference) {
      let reference = exp[0];
      _block = new Some(reference);
    } else {
      _block = Option$None$const;
    }
    let current = _block;
    return new Ok(
      [
        current,
        (new$) => { return [new $p.Exp(new $e.Reference(new$)), zoom]; },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

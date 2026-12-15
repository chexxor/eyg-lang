import * as $infer from "../../../eyg_analysis/eyg/analysis/inference/levels_j/contextual.mjs";
import * as $binding from "../../../eyg_analysis/eyg/analysis/type_/binding.mjs";
import * as $break from "../../../eyg_interpreter/eyg/interpreter/break.mjs";
import * as $expression from "../../../eyg_interpreter/eyg/interpreter/expression.mjs";
import * as $state from "../../../eyg_interpreter/eyg/interpreter/state.mjs";
import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $continuation from "../../../midas/midas/continuation.mjs";
import * as $effect from "../../../midas/midas/effect.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $origin from "../../../ogre/ogre/origin.mjs";
import * as $schema from "../../../untethered/untethered/ledger/schema.mjs";
import * as $client from "../../eyg/hub/client.mjs";
import * as $publisher from "../../eyg/hub/publisher.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
  isEqual,
} from "../../gleam.mjs";

const FILEPATH = "src/eyg/hub/cache.gleam";

export class Module extends $CustomType {
  constructor(value, type_) {
    super();
    this.value = value;
    this.type_ = type_;
  }
}
export const Module$Module = (value, type_) => new Module(value, type_);
export const Module$isModule = (value) => value instanceof Module;
export const Module$Module$value = (value) => value.value;
export const Module$Module$0 = (value) => value.value;
export const Module$Module$type_ = (value) => value.type_;
export const Module$Module$1 = (value) => value.type_;

export class NotRequested extends $CustomType {}
export const FetchStatus$NotRequested$const = new NotRequested();
export const FetchStatus$NotRequested = () => FetchStatus$NotRequested$const;
export const FetchStatus$isNotRequested = (value) =>
  value instanceof NotRequested;

export class Requested extends $CustomType {}
export const FetchStatus$Requested$const = new Requested();
export const FetchStatus$Requested = () => FetchStatus$Requested$const;
export const FetchStatus$isRequested = (value) => value instanceof Requested;

export class Failed extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const FetchStatus$Failed = ($0) => new Failed($0);
export const FetchStatus$isFailed = (value) => value instanceof Failed;
export const FetchStatus$Failed$0 = (value) => value[0];

export class Invalid extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const FetchStatus$Invalid = ($0) => new Invalid($0);
export const FetchStatus$isInvalid = (value) => value instanceof Invalid;
export const FetchStatus$Invalid$0 = (value) => value[0];

export class DependsOn extends $CustomType {
  constructor(dep, env, k, source) {
    super();
    this.dep = dep;
    this.env = env;
    this.k = k;
    this.source = source;
  }
}
export const FetchStatus$DependsOn = (dep, env, k, source) =>
  new DependsOn(dep, env, k, source);
export const FetchStatus$isDependsOn = (value) => value instanceof DependsOn;
export const FetchStatus$DependsOn$dep = (value) => value.dep;
export const FetchStatus$DependsOn$0 = (value) => value.dep;
export const FetchStatus$DependsOn$env = (value) => value.env;
export const FetchStatus$DependsOn$1 = (value) => value.env;
export const FetchStatus$DependsOn$k = (value) => value.k;
export const FetchStatus$DependsOn$2 = (value) => value.k;
export const FetchStatus$DependsOn$source = (value) => value.source;
export const FetchStatus$DependsOn$3 = (value) => value.source;

export class Content extends $CustomType {
  constructor(cid) {
    super();
    this.cid = cid;
  }
}
export const Dependency$Content = (cid) => new Content(cid);
export const Dependency$isContent = (value) => value instanceof Content;
export const Dependency$Content$cid = (value) => value.cid;
export const Dependency$Content$0 = (value) => value.cid;

export class Pinned extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Dependency$Pinned = ($0) => new Pinned($0);
export const Dependency$isPinned = (value) => value instanceof Pinned;
export const Dependency$Pinned$0 = (value) => value[0];

export class ReadyToPull extends $CustomType {}
export const CursorStatus$ReadyToPull$const = new ReadyToPull();
export const CursorStatus$ReadyToPull = () => CursorStatus$ReadyToPull$const;
export const CursorStatus$isReadyToPull = (value) =>
  value instanceof ReadyToPull;

export class Pulling extends $CustomType {}
export const CursorStatus$Pulling$const = new Pulling();
export const CursorStatus$Pulling = () => CursorStatus$Pulling$const;
export const CursorStatus$isPulling = (value) => value instanceof Pulling;

export class Pulled extends $CustomType {}
export const CursorStatus$Pulled$const = new Pulled();
export const CursorStatus$Pulled = () => CursorStatus$Pulled$const;
export const CursorStatus$isPulled = (value) => value instanceof Pulled;

export class PullFailed extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CursorStatus$PullFailed = ($0) => new PullFailed($0);
export const CursorStatus$isPullFailed = (value) => value instanceof PullFailed;
export const CursorStatus$PullFailed$0 = (value) => value[0];

export class FetchModule extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Action$FetchModule = ($0) => new FetchModule($0);
export const Action$isFetchModule = (value) => value instanceof FetchModule;
export const Action$FetchModule$0 = (value) => value[0];

export class PullPackages extends $CustomType {
  constructor(offset) {
    super();
    this.offset = offset;
  }
}
export const Action$PullPackages = (offset) => new PullPackages(offset);
export const Action$isPullPackages = (value) => value instanceof PullPackages;
export const Action$PullPackages$offset = (value) => value.offset;
export const Action$PullPackages$0 = (value) => value.offset;

export class FetchModuleCompleted extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const ActionCompleted$FetchModuleCompleted = ($0, $1) =>
  new FetchModuleCompleted($0, $1);
export const ActionCompleted$isFetchModuleCompleted = (value) =>
  value instanceof FetchModuleCompleted;
export const ActionCompleted$FetchModuleCompleted$0 = (value) => value[0];
export const ActionCompleted$FetchModuleCompleted$1 = (value) => value[1];

export class PullPackagesCompleted extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const ActionCompleted$PullPackagesCompleted = ($0) =>
  new PullPackagesCompleted($0);
export const ActionCompleted$isPullPackagesCompleted = (value) =>
  value instanceof PullPackagesCompleted;
export const ActionCompleted$PullPackagesCompleted$0 = (value) => value[0];

export class Available extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Resource$Available = ($0) => new Available($0);
export const Resource$isAvailable = (value) => value instanceof Available;
export const Resource$Available$0 = (value) => value[0];

export class Unknown extends $CustomType {}
export const Resource$Unknown$const = new Unknown();
export const Resource$Unknown = () => Resource$Unknown$const;
export const Resource$isUnknown = (value) => value instanceof Unknown;

export class Unavailable extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Resource$Unavailable = ($0) => new Unavailable($0);
export const Resource$isUnavailable = (value) => value instanceof Unavailable;
export const Resource$Unavailable$0 = (value) => value[0];

export class Cache extends $CustomType {
  constructor(modules, fetching_modules, releases, packages, cursor, cursor_status) {
    super();
    this.modules = modules;
    this.fetching_modules = fetching_modules;
    this.releases = releases;
    this.packages = packages;
    this.cursor = cursor;
    this.cursor_status = cursor_status;
  }
}
export const Cache$Cache = (modules, fetching_modules, releases, packages, cursor, cursor_status) =>
  new Cache(modules, fetching_modules, releases, packages, cursor, cursor_status);
export const Cache$isCache = (value) => value instanceof Cache;
export const Cache$Cache$modules = (value) => value.modules;
export const Cache$Cache$0 = (value) => value.modules;
export const Cache$Cache$fetching_modules = (value) => value.fetching_modules;
export const Cache$Cache$1 = (value) => value.fetching_modules;
export const Cache$Cache$releases = (value) => value.releases;
export const Cache$Cache$2 = (value) => value.releases;
export const Cache$Cache$packages = (value) => value.packages;
export const Cache$Cache$3 = (value) => value.packages;
export const Cache$Cache$cursor = (value) => value.cursor;
export const Cache$Cache$4 = (value) => value.cursor;
export const Cache$Cache$cursor_status = (value) => value.cursor_status;
export const Cache$Cache$5 = (value) => value.cursor_status;

export class Entry extends $CustomType {
  constructor(version, module, cursor, sequence, cid) {
    super();
    this.version = version;
    this.module = module;
    this.cursor = cursor;
    this.sequence = sequence;
    this.cid = cid;
  }
}
export const Entry$Entry = (version, module, cursor, sequence, cid) =>
  new Entry(version, module, cursor, sequence, cid);
export const Entry$isEntry = (value) => value instanceof Entry;
export const Entry$Entry$version = (value) => value.version;
export const Entry$Entry$0 = (value) => value.version;
export const Entry$Entry$module = (value) => value.module;
export const Entry$Entry$1 = (value) => value.module;
export const Entry$Entry$cursor = (value) => value.cursor;
export const Entry$Entry$2 = (value) => value.cursor;
export const Entry$Entry$sequence = (value) => value.sequence;
export const Entry$Entry$3 = (value) => value.sequence;
export const Entry$Entry$cid = (value) => value.cid;
export const Entry$Entry$4 = (value) => value.cid;

export function dep_to_reference(dep) {
  if (dep instanceof Content) {
    let cid = dep.cid;
    return new $ir.Content(cid);
  } else {
    let release$1 = dep[0];
    return new $ir.Pinned(release$1);
  }
}

export function get_module(cache, ref) {
  let modules = cache.modules;
  let fetching_modules = cache.fetching_modules;
  let $ = $dict.get(modules, ref);
  if ($ instanceof Ok) {
    return $;
  } else {
    let _pipe = $dict.get(fetching_modules, ref);
    let _pipe$1 = $result.unwrap(_pipe, FetchStatus$NotRequested$const);
    return new Error(_pipe$1);
  }
}

export function unbound_release(cache, package$, version) {
  return $dict.get(cache.releases, [package$, version]);
}

/**
 * The latest release of a package.
 */
export function package$(cache, package$) {
  return $dict.get(cache.packages, package$);
}

function module_in_progress(cache, cid) {
  let $ = get_module(cache, cid);
  if ($ instanceof Error) {
    let $1 = $[0];
    if ($1 instanceof NotRequested) {
      return $dict.has_key(cache.fetching_modules, cid);
    } else if ($1 instanceof Requested) {
      return true;
    } else if ($1 instanceof DependsOn) {
      let dep = $1.dep;
      return reference_in_progress(cache, dep_to_reference(dep));
    } else {
      return false;
    }
  } else {
    return false;
  }
}

/**
 * Whether a reference is queued or waiting on a fetch that is still in progress.
 * Failed dependencies are errors, rather than references that are still loading.
 */
export function reference_in_progress(cache, reference) {
  let _block;
  let $ = cache.cursor_status;
  if ($ instanceof ReadyToPull) {
    _block = true;
  } else if ($ instanceof Pulling) {
    _block = true;
  } else {
    _block = false;
  }
  let pulling = _block;
  if (reference instanceof $ir.Content) {
    let cid = reference.cid;
    return module_in_progress(cache, cid);
  } else if (reference instanceof $ir.Package) {
    let name = reference.package;
    let $1 = package$(cache, name);
    if ($1 instanceof Ok) {
      let entry = $1[0];
      return module_in_progress(cache, entry.module);
    } else {
      return pulling;
    }
  } else if (reference instanceof $ir.Version) {
    let name = reference.package;
    let version = reference.version;
    let $1 = unbound_release(cache, name, version);
    if ($1 instanceof Ok) {
      let cid = $1[0];
      return module_in_progress(cache, cid);
    } else {
      return pulling;
    }
  } else if (reference instanceof $ir.Pinned) {
    let release$1 = reference.release;
    let $1 = unbound_release(cache, release$1.package, release$1.version);
    if ($1 instanceof Ok) {
      let cid = $1[0];
      if (!isEqual(cid, release$1.module)) {
        return false;
      } else {
        let cid$1 = $1[0];
        return module_in_progress(cache, cid$1);
      }
    } else {
      let $2 = get_module(cache, release$1.module);
      if ($2 instanceof Error) {
        let $3 = $2[0];
        if ($3 instanceof Failed) {
          return false;
        } else if ($3 instanceof Invalid) {
          return false;
        } else {
          return pulling || module_in_progress(cache, release$1.module);
        }
      } else {
        return pulling || module_in_progress(cache, release$1.module);
      }
    }
  } else {
    return false;
  }
}

export function dep_to_reason(dep) {
  return new $break.UndefinedReference(dep_to_reference(dep));
}

/**
 * Create a new empty cache useful in tests.
 * For most situations start with a ready cache.
 */
export function empty() {
  return new Cache(
    $dict.new$(),
    $dict.new$(),
    $dict.new$(),
    $dict.new$(),
    0,
    CursorStatus$Pulled$const,
  );
}

/**
 * Create a new cache, it is ReadyToPull
 */
export function ready() {
  return new Cache(
    $dict.new$(),
    $dict.new$(),
    $dict.new$(),
    $dict.new$(),
    0,
    CursorStatus$ReadyToPull$const,
  );
}

function follow_reference(cache, reference) {
  if (reference instanceof $ir.Content) {
    let cid = reference.cid;
    return new Ok(cid);
  } else if (reference instanceof $ir.Package) {
    let package$1 = reference.package;
    return $result.map(
      $dict.get(cache.packages, package$1),
      (_use0) => {
        let module$1 = _use0.module;
        return module$1;
      },
    );
  } else if (reference instanceof $ir.Version) {
    let package$1 = reference.package;
    let version = reference.version;
    return $dict.get(cache.releases, [package$1, version]);
  } else if (reference instanceof $ir.Pinned) {
    let package$1 = reference.release.package;
    let version = reference.release.version;
    let module$1 = reference.release.module;
    let $ = $dict.get(cache.releases, [package$1, version]);
    if ($ instanceof Ok) {
      let cid = $[0];
      if (isEqual(cid, module$1)) {
        return $;
      } else {
        return new Error(undefined);
      }
    } else {
      return $;
    }
  } else {
    return new Error(undefined);
  }
}

/**
 * Get the module associated with any kind of reference if the cache has it.
 */
export function get_reference(cache, reference) {
  return $result.try$(
    follow_reference(cache, reference),
    (cid) => { return $dict.get(cache.modules, cid); },
  );
}

/**
 * Check a source with the cache as is
 */
export function infer_sync(loop$return, loop$cache) {
  while (true) {
    let return$ = loop$return;
    let cache = loop$cache;
    if (return$ instanceof $infer.Done) {
      let analysis = return$[0];
      return analysis;
    } else {
      let reference = return$.reference;
      let resume = return$.resume;
      let $ = get_reference(cache, reference);
      if ($ instanceof Ok) {
        let type_ = $[0].type_;
        loop$return = resume(new Ok(type_));
        loop$cache = cache;
      } else {
        loop$return = resume(new Error(undefined));
        loop$cache = cache;
      }
    }
  }
}

/**
 * Find the associated module for a cid.
 */
export function module(cache, cid) {
  let modules = cache.modules;
  let fetching_modules = cache.fetching_modules;
  let $ = $dict.get(modules, cid);
  let $1 = $dict.get(fetching_modules, cid);
  if ($ instanceof Ok) {
    let module$1 = $[0];
    return new Available(module$1);
  } else if ($1 instanceof Ok) {
    let $2 = $1[0];
    if ($2 instanceof NotRequested) {
      return Resource$Unknown$const;
    } else if ($2 instanceof Requested) {
      return Resource$Unknown$const;
    } else if ($2 instanceof Failed) {
      return Resource$Unknown$const;
    } else if ($2 instanceof Invalid) {
      let reason = $2[0];
      return new Unavailable(reason);
    } else {
      return Resource$Unknown$const;
    }
  } else {
    return Resource$Unknown$const;
  }
}

export function release_code(cache, release) {
  let package$1 = release.package;
  let version = release.version;
  let module$1 = release.module;
  let $ = $dict.get(cache.releases, [package$1, version]);
  if ($ instanceof Ok) {
    let cid = $[0];
    if (isEqual(cid, module$1)) {
      return $dict.get(cache.modules, cid);
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

/**
 * Find a release if it is valid.
 * TODO remove
 */
export function release(cache, release) {
  let package$1 = release.package;
  let version = release.version;
  let module$1 = release.module;
  let $ = version > 0;
  if ($) {
    let $1 = $dict.get(cache.releases, [package$1, version]);
    if ($1 instanceof Ok) {
      let cid = $1[0];
      if (isEqual(cid, module$1)) {
        return new Available(module$1);
      } else {
        return new Unavailable(undefined);
      }
    } else {
      return Resource$Unknown$const;
    }
  } else {
    return new Unavailable(undefined);
  }
}

export function types(context) {
  let modules = context.modules;
  return $dict.map_values(modules, (_, module) => { return module.type_; });
}

function set_status(cache, cid, status) {
  let fetching_modules = $dict.insert(cache.fetching_modules, cid, status);
  return new Cache(
    cache.modules,
    fetching_modules,
    cache.releases,
    cache.packages,
    cache.cursor,
    cache.cursor_status,
  );
}

/**
 * Queue a cid to be fetching, if not already processing.
 * Use `flush` to get the external effect.
 */
export function fetch(loop$cache, loop$cid) {
  while (true) {
    let cache = loop$cache;
    let cid = loop$cid;
    let modules = cache.modules;
    let fetching_modules = cache.fetching_modules;
    let $ = $dict.get(modules, cid);
    let $1 = $dict.get(fetching_modules, cid);
    if ($1 instanceof Ok) {
      let $2 = $1[0];
      if ($2 instanceof NotRequested) {
        return cache;
      } else if ($2 instanceof Requested) {
        return cache;
      } else if ($2 instanceof Failed) {
        return set_status(cache, cid, FetchStatus$NotRequested$const);
      } else if ($2 instanceof Invalid) {
        return cache;
      } else {
        let $3 = $2.dep;
        if ($3 instanceof Content) {
          let dep = $3.cid;
          loop$cache = cache;
          loop$cid = dep;
        } else {
          return cache;
        }
      }
    } else if ($ instanceof Ok) {
      return cache;
    } else {
      return set_status(cache, cid, FetchStatus$NotRequested$const);
    }
  }
}

export function fetch_all(cache, cids) {
  return $list.fold(cids, cache, fetch);
}

/**
 * Start pulling packages. Each non-empty response queues the next page, and
 * an empty response completes the pull.
 */
export function pull(cache) {
  let cursor_status = cache.cursor_status;
  let _block;
  if (cursor_status instanceof ReadyToPull) {
    _block = cursor_status;
  } else if (cursor_status instanceof Pulling) {
    _block = cursor_status;
  } else if (cursor_status instanceof Pulled) {
    _block = CursorStatus$ReadyToPull$const;
  } else {
    _block = CursorStatus$ReadyToPull$const;
  }
  let cursor_status$1 = _block;
  return new Cache(
    cache.modules,
    cache.fetching_modules,
    cache.releases,
    cache.packages,
    cache.cursor,
    cursor_status$1,
  );
}

/**
 * Return all the queued actions in a cache.
 */
export function flush(cache) {
  let fetching_modules = cache.fetching_modules;
  let cursor = cache.cursor;
  let cursor_status = cache.cursor_status;
  let $ = $dict.fold(
    fetching_modules,
    [$dict.new$(), $List$Empty$const],
    (acc, cid, status) => {
      let updated = acc[0];
      let cids = acc[1];
      if (status instanceof NotRequested) {
        return [
          $dict.insert(updated, cid, FetchStatus$Requested$const),
          listPrepend(new FetchModule(cid), cids),
        ];
      } else {
        return [$dict.insert(updated, cid, status), cids];
      }
    },
  );
  let fetching_modules$1 = $[0];
  let effects = $[1];
  let _block;
  if (cursor_status instanceof ReadyToPull) {
    _block = [
      CursorStatus$Pulling$const,
      listPrepend(new PullPackages(cursor), effects),
    ];
  } else if (cursor_status instanceof Pulling) {
    _block = [CursorStatus$Pulling$const, effects];
  } else if (cursor_status instanceof Pulled) {
    _block = [CursorStatus$Pulled$const, effects];
  } else {
    let reason = cursor_status[0];
    _block = [new PullFailed(reason), effects];
  }
  let $1 = _block;
  let cursor_status$1 = $1[0];
  let effects$1 = $1[1];
  return [
    new Cache(
      cache.modules,
      fetching_modules$1,
      cache.releases,
      cache.packages,
      cache.cursor,
      cursor_status$1,
    ),
    effects$1,
  ];
}

export function compute(action, origin, fetch, hash) {
  if (action instanceof FetchModule) {
    let cid = action[0];
    return $continuation.then$(
      $client.fetch_module(cid, origin, fetch, hash),
      (result) => {
        return $continuation.return$(new FetchModuleCompleted(cid, result));
      },
    );
  } else {
    let offset = action.offset;
    return $continuation.then$(
      $client.pull_packages(
        new $schema.PullParameters(offset, 1000, $List$Empty$const),
        origin,
        fetch,
      ),
      (result) => {
        return $continuation.return$(new PullPackagesCompleted(result));
      },
    );
  }
}

/**
 * Execute code in an environment with no effects implemented
 */
export function loop(loop$return, loop$cache, loop$resume) {
  while (true) {
    let return$ = loop$return;
    let cache = loop$cache;
    let resume = loop$resume;
    if (return$ instanceof Error) {
      let $ = return$[0][0];
      if ($ instanceof $break.UndefinedReference) {
        let $1 = $.reference;
        if ($1 instanceof $ir.Content) {
          let env = return$[0][2];
          let k = return$[0][3];
          let cid = $1.cid;
          let $2 = $dict.get(cache.modules, cid);
          if ($2 instanceof Ok) {
            let value = $2[0].value;
            loop$return = resume(value, env, k);
            loop$cache = cache;
            loop$resume = resume;
          } else {
            return [return$, fetch(cache, cid)];
          }
        } else if ($1 instanceof $ir.Pinned) {
          let env = return$[0][2];
          let k = return$[0][3];
          let release$1 = $1.release;
          let package$1 = release$1.package;
          let version = release$1.version;
          let module$1 = release$1.module;
          let $2 = $dict.get(cache.releases, [package$1, version]);
          if ($2 instanceof Ok) {
            let cid = $2[0];
            if (isEqual(cid, module$1)) {
              let $3 = $dict.get(cache.modules, cid);
              if ($3 instanceof Ok) {
                let value = $3[0].value;
                loop$return = resume(value, env, k);
                loop$cache = cache;
                loop$resume = resume;
              } else {
                return [return$, fetch(cache, cid)];
              }
            } else {
              return [return$, cache];
            }
          } else if (version > 0) {
            return [return$, pull(cache)];
          } else {
            return [return$, cache];
          }
        } else {
          return [return$, cache];
        }
      } else {
        return [return$, cache];
      }
    } else {
      return [return$, cache];
    }
  }
}

/**
 * When the evaluation of a module is unblocked by the return of a cid
 * Only ever resolves 1 or none, so returns a list that is flat mapped over
 * 
 * @ignore
 */
function handle_return(cache, cid, source, return$) {
  let $ = loop(return$, cache, $expression.resume);
  let return$1 = $[0];
  let cache$1 = $[1];
  if (return$1 instanceof Ok) {
    let value = return$1[0];
    let fetching_modules = $dict.delete$(cache$1.fetching_modules, cid);
    let _block;
    let _pipe = $infer.pure();
    let _pipe$1 = $infer.check_with_references(_pipe, types(cache$1), source);
    _block = $infer.poly_type(_pipe$1);
    let type_ = _block;
    let new$ = new Module(value, type_);
    let modules = $dict.insert(cache$1.modules, cid, new$);
    let cache$2 = new Cache(
      modules,
      fetching_modules,
      cache$1.releases,
      cache$1.packages,
      cache$1.cursor,
      cache$1.cursor_status,
    );
    return [cache$2, listPrepend([cid, new Ok(value)], $List$Empty$const)];
  } else {
    let $1 = return$1[0][0];
    if ($1 instanceof $break.UndefinedReference) {
      let $2 = $1.reference;
      if ($2 instanceof $ir.Content) {
        let env = return$1[0][2];
        let k = return$1[0][3];
        let dep = $2.cid;
        let $3 = $dict.get(cache$1.fetching_modules, dep);
        if ($3 instanceof Ok) {
          let $4 = $3[0];
          if ($4 instanceof Invalid) {
            let reason = $4[0];
            let cache$2 = set_status(cache$1, cid, new Invalid(reason));
            return [
              cache$2,
              listPrepend([cid, new Error(reason)], $List$Empty$const),
            ];
          } else {
            let status = new DependsOn(new Content(dep), env, k, source);
            let cache$2 = set_status(cache$1, cid, status);
            return [cache$2, $List$Empty$const];
          }
        } else {
          let status = new DependsOn(new Content(dep), env, k, source);
          let cache$2 = set_status(cache$1, cid, status);
          return [cache$2, $List$Empty$const];
        }
      } else if ($2 instanceof $ir.Pinned) {
        let r = $1;
        let env = return$1[0][2];
        let k = return$1[0][3];
        let release$1 = $2.release;
        let package$1 = release$1.package;
        let version = release$1.version;
        let module$1 = release$1.module;
        let $3 = $dict.get(cache$1.releases, [package$1, version]);
        if ($3 instanceof Ok) {
          let dep = $3[0];
          if (!isEqual(dep, module$1)) {
            let cache$2 = set_status(cache$1, cid, new Invalid(r));
            return [
              cache$2,
              listPrepend([cid, new Error(r)], $List$Empty$const),
            ];
          } else {
            let dep$1 = $3[0];
            let $4 = $dict.get(cache$1.fetching_modules, dep$1);
            if ($4 instanceof Ok) {
              let $5 = $4[0];
              if ($5 instanceof Invalid) {
                let reason = $5[0];
                let cache$3 = set_status(cache$1, cid, new Invalid(reason));
                return [
                  cache$3,
                  listPrepend([cid, new Error(reason)], $List$Empty$const),
                ];
              } else {
                let status = new DependsOn(new Content(dep$1), env, k, source);
                return [set_status(cache$1, cid, status), $List$Empty$const];
              }
            } else {
              let status = new DependsOn(new Content(dep$1), env, k, source);
              return [set_status(cache$1, cid, status), $List$Empty$const];
            }
          }
        } else {
          let status = new DependsOn(new Pinned(release$1), env, k, source);
          let cache$2 = set_status(cache$1, cid, status);
          return [cache$2, $List$Empty$const];
        }
      } else {
        let reason = $1;
        let cache$2 = set_status(cache$1, cid, new Invalid(reason));
        return [
          cache$2,
          listPrepend([cid, new Error(reason)], $List$Empty$const),
        ];
      }
    } else {
      let reason = $1;
      let cache$2 = set_status(cache$1, cid, new Invalid(reason));
      return [cache$2, listPrepend([cid, new Error(reason)], $List$Empty$const)];
    }
  }
}

/**
 * Find all the in progress modules that are blocked by a specific cid.
 * 
 * @ignore
 */
function blocked_by(fetching_modules, resolved_cid) {
  return $dict.fold(
    fetching_modules,
    $List$Empty$const,
    (resumable, module, status) => {
      if (status instanceof DependsOn) {
        let $ = status.dep;
        if ($ instanceof Content) {
          let dep = $.cid;
          if (isEqual(dep, resolved_cid)) {
            let env = status.env;
            let k = status.k;
            let source = status.source;
            return listPrepend([module, env, k, source], resumable);
          } else {
            return resumable;
          }
        } else {
          return resumable;
        }
      } else {
        return resumable;
      }
    },
  );
}

/**
 * queue is resolutions that need to be cascaded
 * done is the resolutions that have been cascaded to return to the caller
 * 
 * @ignore
 */
function cascade(loop$cache, loop$queue, loop$done) {
  while (true) {
    let cache = loop$cache;
    let queue = loop$queue;
    let done = loop$done;
    if (queue instanceof $Empty) {
      return [cache, done];
    } else {
      let rest_queue = queue.tail;
      let resolved_cid = queue.head[0];
      let result = queue.head[1];
      let to_resume = blocked_by(cache.fetching_modules, resolved_cid);
      let $ = $list.fold(
        to_resume,
        [cache, rest_queue],
        (acc, item) => {
          let cache$1 = acc[0];
          let q = acc[1];
          let cid = item[0];
          let env = item[1];
          let k = item[2];
          let source = item[3];
          if (result instanceof Ok) {
            let value = result[0];
            let return$ = $expression.resume(value, env, k);
            let $1 = handle_return(cache$1, cid, source, return$);
            let cache$2 = $1[0];
            let new$ = $1[1];
            return [cache$2, $list.append(new$, q)];
          } else {
            let reason = result[0];
            let cache$2 = set_status(cache$1, cid, new Invalid(reason));
            return [cache$2, listPrepend([cid, new Error(reason)], q)];
          }
        },
      );
      let cache$1 = $[0];
      let remaining = $[1];
      loop$cache = cache$1;
      loop$queue = remaining;
      loop$done = listPrepend([resolved_cid, result], done);
    }
  }
}

/**
 * Update the cache with the result of pulling the releases
 */
export function pulled(cache, cursor, release) {
  let p = release.package;
  let v = release.version;
  let m = release.module;
  let $ = $dict.fold(
    cache.fetching_modules,
    [$List$Empty$const, $List$Empty$const],
    (acc, module, status) => {
      let resumable = acc[0];
      let invalid = acc[1];
      if (status instanceof DependsOn) {
        let $1 = status.dep;
        if ($1 instanceof Pinned) {
          let dep = $1[0];
          if (
            ((dep.package === p) && (dep.version === v)) && (isEqual(
              dep.module,
              m
            ))
          ) {
            let env = status.env;
            let k = status.k;
            let source = status.source;
            return [listPrepend([module, env, k, source], resumable), invalid];
          } else {
            let dep$1 = $1[0];
            if ((dep$1.package === p) && (dep$1.version === v)) {
              let reason = new $break.UndefinedReference(new $ir.Pinned(dep$1));
              return [
                resumable,
                listPrepend([module, new Error(reason)], invalid),
              ];
            } else {
              return [resumable, invalid];
            }
          }
        } else {
          return [resumable, invalid];
        }
      } else {
        return [resumable, invalid];
      }
    },
  );
  let unblocked = $[0];
  let invalid = $[1];
  let cache$1 = $list.fold(
    invalid,
    cache,
    (cache, reason) => {
      let module$1;
      let reason$1;
      let $1 = reason[1];
      if ($1 instanceof Error) {
        module$1 = reason[0];
        reason$1 = $1[0];
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "eyg/hub/cache",
          565,
          "pulled",
          "Pattern match failed, no pattern matched the value.",
          {
            value: reason,
            start: 18424,
            end: 18468,
            pattern_start: 18435,
            pattern_end: 18459
          }
        )
      }
      return set_status(cache, module$1, new Invalid(reason$1));
    },
  );
  let releases = $dict.insert(cache$1.releases, [p, v], m);
  let cache$2 = new Cache(
    cache$1.modules,
    cache$1.fetching_modules,
    releases,
    cache$1.packages,
    cursor,
    cache$1.cursor_status,
  );
  let $1 = $dict.get(cache$2.modules, m);
  if ($1 instanceof Ok) {
    let value = $1[0].value;
    let $2 = $list.fold(
      unblocked,
      [cache$2, $List$Empty$const],
      (acc, unblocked) => {
        let cache$3 = acc[0];
        let queue = acc[1];
        let module$1 = unblocked[0];
        let env = unblocked[1];
        let k = unblocked[2];
        let source = unblocked[3];
        let return$ = $expression.resume(value, env, k);
        let $3 = handle_return(cache$3, module$1, source, return$);
        let cache$4 = $3[0];
        let new$ = $3[1];
        return [cache$4, $list.append(new$, queue)];
      },
    );
    let cache$3 = $2[0];
    let resolved = $2[1];
    return cascade(cache$3, $list.append(resolved, invalid), $List$Empty$const);
  } else {
    let _block;
    if (unblocked instanceof $Empty) {
      _block = cache$2;
    } else {
      _block = fetch(cache$2, m);
    }
    let cache$3 = _block;
    let cache$4 = $list.fold(
      unblocked,
      cache$3,
      (cache, unblocked) => {
        let module$1 = unblocked[0];
        let env = unblocked[1];
        let k = unblocked[2];
        let source = unblocked[3];
        return set_status(
          cache,
          module$1,
          new DependsOn(new Content(m), env, k, source),
        );
      },
    );
    return cascade(cache$4, invalid, $List$Empty$const);
  }
}

function record_latest(cache, release, entry) {
  let package$1 = release.package;
  let version = release.version;
  let module$1 = release.module;
  let cursor = entry.cursor;
  let cid = entry.cid;
  let sequence = entry.sequence;
  let _block;
  let $ = $dict.get(cache.packages, package$1);
  if ($ instanceof Ok) {
    let seen = $[0].cursor;
    if (seen >= cursor) {
      _block = cache.packages;
    } else {
      _block = $dict.insert(
        cache.packages,
        package$1,
        new Entry(version, module$1, cursor, sequence, cid),
      );
    }
  } else {
    _block = $dict.insert(
      cache.packages,
      package$1,
      new Entry(version, module$1, cursor, sequence, cid),
    );
  }
  let packages = _block;
  return new Cache(
    cache.modules,
    cache.fetching_modules,
    cache.releases,
    packages,
    cache.cursor,
    cache.cursor_status,
  );
}

export function pull_packages_completed(cache, result) {
  if (result instanceof Ok) {
    let entries = result[0];
    let _block;
    if (entries instanceof $Empty) {
      _block = CursorStatus$Pulled$const;
    } else {
      _block = CursorStatus$ReadyToPull$const;
    }
    let cursor_status = _block;
    let $ = $list.fold(
      entries,
      [cache, $List$Empty$const],
      (acc, entry) => {
        let cache$1 = acc[0];
        let done = acc[1];
        let $1 = $json.parse(entry.payload, $publisher.decoder());
        if ($1 instanceof Ok) {
          let payload = $1[0];
          let $2 = payload.content;
          let package$1 = $2.package;
          let version = $2.version;
          let module$1 = $2.module;
          let release$1 = new $ir.Release(package$1, version, module$1);
          let cache$2 = record_latest(cache$1, release$1, entry);
          let $3 = pulled(cache$2, entry.cursor, release$1);
          let cache$3 = $3[0];
          let new$ = $3[1];
          return [cache$3, $list.append(done, new$)];
        } else {
          return [
            new Cache(
              cache$1.modules,
              cache$1.fetching_modules,
              cache$1.releases,
              cache$1.packages,
              entry.cursor,
              cache$1.cursor_status,
            ),
            done,
          ];
        }
      },
    );
    let cache$1 = $[0];
    let done = $[1];
    return [
      new Cache(
        cache$1.modules,
        cache$1.fetching_modules,
        cache$1.releases,
        cache$1.packages,
        cache$1.cursor,
        cursor_status,
      ),
      done,
    ];
  } else {
    let reason = result[0];
    return [
      new Cache(
        cache.modules,
        cache.fetching_modules,
        cache.releases,
        cache.packages,
        cache.cursor,
        new PullFailed(reason),
      ),
      $List$Empty$const,
    ];
  }
}

function with_module(cache, cid, source) {
  let return$ = $expression.execute(source, $List$Empty$const);
  let $ = handle_return(cache, cid, source, return$);
  let cache$1 = $[0];
  let new$ = $[1];
  return cascade(cache$1, new$, $List$Empty$const);
}

/**
 * Evaluates a newly arrived module and attempts to resolve anything waiting on it.
 */
export function fetch_module_completed(cache, cid, result) {
  if (result instanceof Ok) {
    let source = result[0];
    return with_module(cache, cid, source);
  } else {
    let reason = result[0];
    let cache$1 = set_status(cache, cid, new Failed(reason));
    return [cache$1, $List$Empty$const];
  }
}

/**
 * Handle the `ActionCompleted` message from a finished task
 */
export function update(cache, message, map_meta) {
  if (message instanceof FetchModuleCompleted) {
    let cid = message[0];
    let result = message[1];
    let result$1 = $result.map(
      result,
      (_capture) => { return $ir.map_annotation(_capture, map_meta); },
    );
    return fetch_module_completed(cache, cid, result$1);
  } else {
    let result = message[0];
    return pull_packages_completed(cache, result);
  }
}

function requires_pull(cache, reference) {
  if (reference instanceof $ir.Content) {
    return false;
  } else if (reference instanceof $ir.Package) {
    let package$1 = reference.package;
    return $result.is_error($dict.get(cache.packages, package$1));
  } else if (reference instanceof $ir.Version) {
    let package$1 = reference.package;
    let version = reference.version;
    return $result.is_error($dict.get(cache.releases, [package$1, version]));
  } else if (reference instanceof $ir.Pinned) {
    let release$1 = reference.release;
    return $result.is_error(
      $dict.get(cache.releases, [release$1.package, release$1.version]),
    );
  } else {
    return false;
  }
}

export function prepare(cache, source) {
  let references = $ir.list_references(source);
  let cids = $list.filter_map(
    references,
    (ref) => {
      if (ref instanceof $ir.Content) {
        let cid = ref.cid;
        return new Ok(cid);
      } else if (ref instanceof $ir.Package) {
        return new Error(undefined);
      } else if (ref instanceof $ir.Version) {
        return new Error(undefined);
      } else if (ref instanceof $ir.Pinned) {
        let release$1 = ref.release;
        return new Ok(release$1.module);
      } else {
        return new Error(undefined);
      }
    },
  );
  let cache$1 = fetch_all(cache, cids);
  let $ = $list.any(
    references,
    (_capture) => { return requires_pull(cache$1, _capture); },
  );
  if ($) {
    return pull(cache$1);
  } else {
    return cache$1;
  }
}

/**
 * execute code without looking up new values if not already present in the cache.
 */
export function static_loop(loop$return, loop$cache, loop$resume) {
  while (true) {
    let return$ = loop$return;
    let cache = loop$cache;
    let resume = loop$resume;
    if (return$ instanceof Error) {
      let $ = return$[0][0];
      if ($ instanceof $break.UndefinedReference) {
        let $1 = $.reference;
        if ($1 instanceof $ir.Content) {
          let env = return$[0][2];
          let k = return$[0][3];
          let cid = $1.cid;
          let $2 = $dict.get(cache.modules, cid);
          if ($2 instanceof Ok) {
            let value = $2[0].value;
            loop$return = resume(value, env, k);
            loop$cache = cache;
            loop$resume = resume;
          } else {
            return return$;
          }
        } else if ($1 instanceof $ir.Package) {
          let env = return$[0][2];
          let k = return$[0][3];
          let package$1 = $1.package;
          let $2 = $dict.get(cache.packages, package$1);
          if ($2 instanceof Ok) {
            let module$1 = $2[0].module;
            let $3 = $dict.get(cache.modules, module$1);
            if ($3 instanceof Ok) {
              let value = $3[0].value;
              loop$return = resume(value, env, k);
              loop$cache = cache;
              loop$resume = resume;
            } else {
              return return$;
            }
          } else {
            return return$;
          }
        } else if ($1 instanceof $ir.Version) {
          let env = return$[0][2];
          let k = return$[0][3];
          let package$1 = $1.package;
          let version = $1.version;
          let $2 = $dict.get(cache.releases, [package$1, version]);
          if ($2 instanceof Ok) {
            let cid = $2[0];
            let $3 = $dict.get(cache.modules, cid);
            if ($3 instanceof Ok) {
              let value = $3[0].value;
              loop$return = resume(value, env, k);
              loop$cache = cache;
              loop$resume = resume;
            } else {
              return return$;
            }
          } else {
            return return$;
          }
        } else if ($1 instanceof $ir.Pinned) {
          let env = return$[0][2];
          let k = return$[0][3];
          let release$1 = $1.release;
          let package$1 = release$1.package;
          let version = release$1.version;
          let module$1 = release$1.module;
          let $2 = $dict.get(cache.releases, [package$1, version]);
          if ($2 instanceof Ok) {
            let cid = $2[0];
            if (isEqual(cid, module$1)) {
              let $3 = $dict.get(cache.modules, cid);
              if ($3 instanceof Ok) {
                let value = $3[0].value;
                loop$return = resume(value, env, k);
                loop$cache = cache;
                loop$resume = resume;
              } else {
                return return$;
              }
            } else {
              return return$;
            }
          } else {
            return return$;
          }
        } else {
          return return$;
        }
      } else {
        return return$;
      }
    } else {
      return return$;
    }
  }
}

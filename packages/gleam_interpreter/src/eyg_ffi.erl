-module(eyg_ffi).

%% BEAM target stubs for the FFI surface.
%%
%% Host FFI modules are JavaScript (`ffi_ffi.mjs`) and cannot be loaded on the
%% BEAM, so on this target the registry is empty - no host name is grantable,
%% which is the state the interpreter was in before FFI existed - and every
%% explicit FFI request answers with the runtime it needs. The JavaScript
%% target performs these operations; see `ffi_ffi.mjs` beside this file.

-export([
    register_module/2,
    read_module/1,
    exports_module/1,
    registry_json/0,
    call_module/3
]).

register_module(_Module, _Declarations) -> 0.

read_module(_Module) ->
    <<"{\"ok\": false, \"payload\": \"FFI host modules require the JavaScript runtime\"}">>.

exports_module(_Module) ->
    <<"{\"ok\": false, \"payload\": \"FFI host modules require the JavaScript runtime\"}">>.

registry_json() -> <<"[]">>.

call_module(_Module, _Export, _Args) ->
    <<"{\"ok\": false, \"error\": \"FFI host modules require the JavaScript runtime\"}">>.
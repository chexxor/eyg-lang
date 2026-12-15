-module(lustre@runtime@app).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([configure/1, configure_server_component/1]).
-export_type([app/3, config/1, option/1]).
-moduledoc(false).

-type app(MIF, MIG, MIH) :: {app, gleam@option:option(gleam@erlang@process:name(lustre@runtime@server@runtime:message(MIH))), fun((MIF) -> {MIG, lustre@effect:effect(MIH)}), fun((MIG, MIH) -> {MIG, lustre@effect:effect(MIH)}), fun((MIG) -> lustre@vdom@vnode:element(MIH)), config(MIH)}.

-type config(MII) :: {config, boolean(), boolean(), boolean(), list({binary(), fun((binary()) -> {ok, MII} | {error, nil})}), list({binary(), gleam@dynamic@decode:decoder(MII)}), list({binary(), gleam@dynamic@decode:decoder(MII)}), boolean(), gleam@option:option(fun((binary()) -> MII)), gleam@option:option(MII), gleam@option:option(fun((binary()) -> MII)), gleam@option:option(fun((boolean()) -> MII)), gleam@option:option(MII), gleam@option:option(MII), gleam@option:option(MII)}.

-type option(MIJ) :: {option, fun((config(MIJ)) -> config(MIJ))}.

-spec configure(list(option(MIK))) -> config(MIK).
-doc(false).
configure(Options) ->
    gleam@list:fold(Options, {config, true, true, false, [], [], [], false, none, none, none, none, none, none, none}, fun(Config, Option) ->
        (erlang:element(2, Option))(Config)
    end).

-spec configure_server_component(config(MIO)) -> lustre@runtime@server@runtime:config(MIO).
-doc(false).
configure_server_component(Config) ->
    {config, erlang:element(2, Config), erlang:element(3, Config), maps:from_list(lists:reverse(erlang:element(5, Config))), maps:from_list(lists:reverse(erlang:element(6, Config))), maps:from_list(lists:reverse(erlang:element(7, Config))), erlang:element(13, Config), erlang:element(15, Config)}.


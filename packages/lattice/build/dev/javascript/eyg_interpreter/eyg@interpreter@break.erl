-module(eyg@interpreter@break).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export_type([reason/2]).

-type reason(JVV, JVW) :: {not_a_function, eyg@interpreter@value:value(JVV, JVW)} | {undefined_variable, binary()} | {undefined_builtin, binary()} | {undefined_reference, eyg@ir@tree:reference_()} | vacant | {no_match, eyg@interpreter@value:value(JVV, JVW)} | {unhandled_effect, binary(), eyg@interpreter@value:value(JVV, JVW)} | {incorrect_term, binary(), eyg@interpreter@value:value(JVV, JVW)} | {missing_field, binary()} | {unrepresentable, binary(), list(eyg@interpreter@value:value(JVV, JVW))}.


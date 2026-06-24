:- use_module(library(statistics)).

old_get_state(Var, Value) :-
    nb_getval(Var, Value).

new_get_state(Var, Value) :-
    ( atom(Var) ->
        ( nb_current(Var, Stored) ->
            true
        ;   Stored = [],
            nb_setval(Var, Stored)
        ),
        Value = Stored
    ;   nb_getval(Var, Value)
    ).

:- initialization(main, main).

main([IterationsArg]) :-
    atom_number(IterationsArg, Iterations),
    nb_setval(bench_state, [a,b,c,d,e,f,g,h,i,j]),
    bench(old_get_state_existing, Iterations, old_get_state(bench_state, _)),
    bench(new_get_state_existing, Iterations, new_get_state(bench_state, _)),
    bench(raw_nb_getval_existing, Iterations, nb_getval(bench_state, _)),
    bench(raw_nb_current_existing, Iterations, nb_current(bench_state, _)),
    missing_state_check,
    halt.
main(_) :-
    format(user_error, 'Usage: swipl -q -s bench_get_state_minimal.pl -- <iterations>~n', []),
    halt(2).

bench(Name, Iterations, Goal) :-
    warmup(Goal),
    garbage_collect,
    statistics(cputime, Cpu0),
    statistics(walltime, [Wall0, _]),
    statistics(inferences, Inf0),
    forall(between(1, Iterations, _), call(Goal)),
    statistics(inferences, Inf1),
    statistics(walltime, [Wall1, _]),
    statistics(cputime, Cpu1),
    Cpu is Cpu1 - Cpu0,
    WallMs is Wall1 - Wall0,
    Inferences is Inf1 - Inf0,
    PerCallNs is Cpu * 1000000000 / Iterations,
    format(
        '~w: iterations=~D cpu_sec=~6f wall_ms=~D ns_per_call=~2f inferences=~D~n',
        [Name, Iterations, Cpu, WallMs, PerCallNs, Inferences]
    ).

warmup(Goal) :-
    forall(between(1, 10000, _), call(Goal)).

missing_state_check :-
    catch(old_get_state(bench_missing_state, OldValue), OldError, true),
    catch(new_get_state(bench_missing_state_new, NewValue), NewError, true),
    print_missing_result(old_get_state_missing, OldValue, OldError),
    print_missing_result(new_get_state_missing, NewValue, NewError).

print_missing_result(Name, Value, Error) :-
    ( var(Error) ->
        format('~w: success value=~q~n', [Name, Value])
    ;   format('~w: throws error=~q~n', [Name, Error])
    ).

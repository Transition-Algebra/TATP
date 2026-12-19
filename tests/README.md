# Regression tests

`tests/run-tests.sh` runs every `tests/*.ta` file and every example listed in
`tests/examples.list`, and compares the results of their commands (the
`Reducing ...` and `Checking ...` blocks of the output) with
`tests/expected/NAME.out`. It is also run by `make check`.

    tests/run-tests.sh                         # all tests
    tests/run-tests.sh tests/reduce-prefilter.ta examples/fg.ta
    tests/run-tests.sh --update                # regenerate expected outputs

Maude 3.2 or newer must be in the `PATH`, or given in the `MAUDE` variable
(a shell alias is not enough: the script does not see it).
Each test is stopped and counted as failed after `TIMEOUT` seconds (default
300), e.g. `TIMEOUT=60 tests/run-tests.sh`.

- `reduce-transitions.ta`: transition search of `reduce` (CCS, Institute).
  `t14` and `t15` must not reduce to `true`: transitions are not closed under
  contexts.
- `reduce-equation-matches.ta`: an equation whose condition fails at its first
  match must still be tried at its other matches, with both strategies.
- `reduce-prefilter.ta`: the `metaXmatch` pre-filter of the `axiom-order`
  strategy with identities, `assoc`/`comm`, overloading and constants.
- `reduce-cycles.ta`: cycles in the transition search must be cut, without
  bounds, so that the search terminates.
- `reduce-choice.ta`: choices alone, under a star and followed by more actions.
- `reduce-strategy.ta`: `set reduce strategy`; both strategies on the same
  terms, and the default one (leftmost-innermost) on polynomial division
  against `red`.
- `reduce-ratpoly.ta`: `reduce` must agree with `red` (modulo the printing
  order of AC arguments).

Expected outputs should only be regenerated after checking that the new
results are correct.

# A MiniZinc solver tap

## How do I install these formulae?

`brew install dekker1/minizinc/<formula>`

Or `brew tap dekker1/minizinc` and then `brew install <formula>`.

## MiniZinc solvers included in this tap:

- [Choco](https://choco-solver.org) - `brew install dekker1/minizinc/choco`
- [Chuffed](https://github.com/chuffed/chuffed) - `brew install dekker1/minizinc/chuffed`
- [Huub](https://github.com/huub-solver/huub) - `brew install dekker1/minizinc/huub`
- [flatzingo](https://github.com/potassco/flatzingo) - `brew install dekker1/minizinc/flatzingo`
- [FindMUS](https://gitlab.com/minizinc/FindMUS) - `brew install dekker1/minizinc/findmus`
- [Geas](https://bitbucket.org/gkgange/geas) - `brew install dekker1/minizinc/geas`
- [JaCoP](https://github.com/radsz/jacop/) - `brew install dekker1/minizinc/jacop`
- [NuCS](https://github.com/yangeorget/nucs) - `brew install dekker1/minizinc/nucs`
- [fzn-oscar-cbls](https://bitbucket.org/oscarlib/oscar/) - `brew install dekker1/minizinc/fzn-oscar-cbls`
- [Parasol](https://github.com/Portfolio-Solver-Platform/parasol) - `brew install dekker1/minizinc/parasol`
  - A portfolio solver: it runs the other MiniZinc solvers that are installed.
- [Picat SAT](https://github.com/hakank/fzn_picat_sat) - `brew install dekker1/minizinc/fzn-picat`
  - The compiled FlatZinc solver of [Picat](http://picat-lang.org), as used in the MiniZinc Challenge. It does not need the Picat package in Homebrew core.
- [Pumpkin](https://github.com/ConSol-Lab/Pumpkin) - `brew install dekker1/minizinc/pumpkin`
- [Sabori CSP](https://github.com/tofjw/sabori_csp) - `brew install dekker1/minizinc/sabori-csp`
- [Yuck](https://github.com/informarte/yuck/) - `brew install dekker1/minizinc/yuck`


## MiniZinc SAT solvers included in this tap (solver interface not yet released):

- [OpenWBO](https://github.com/sat-group/open-wbo) - `brew install dekker1/minizinc/open-wbo`

## MiniZinc solvers included in Homebrew core:

- [Gecode](https://www.gecode.org) - `brew install gecode`
- [OR-Tools](https://developers.google.com/optimization/) - `brew install or-tools`
- [SCIP](https://www.scipopt.org) - `brew install scip`

## Related tools included in this tap:

- [Clingcon](https://potassco.org/) - `brew install dekker1/minizinc/clingcon`
  - An answer set solver for constraint logic programs building upon the answer set solver Clingo.
- [fzn2lp](https://github.com/potassco/fzn2lp) - `brew install dekker1/minizinc/fzn2lp`
  - A converter from FlatZinc into an ASP fact format.
- [mzn2feat](https://github.com/CP-Unibo/mzn2feat) - `brew install dekker1/minizinc/mzn2feat`
  - A feature extractor for MiniZinc, FlatZinc and XCSP models. Parasol uses it to select solvers.

## Documentation

`brew help`, `man brew` or check [Homebrew's documentation](https://docs.brew.sh).

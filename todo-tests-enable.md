# Enable disabled tests (todo)

Disabled Boost test registrations found by `grep -rn 'disabled()' --include="*.cpp"`. Enable incrementally, one test/file at a time, with TDD and CI verification.

## Disabled tests

- libskrypt/tests/DisjConjTest.cpp
- libskrypt/tests/Modules.cpp
- libskrypt/tests/TestExpPrecedence.cpp
- omnn/math/test/Limit_test.cpp
- omnn/math/test/Polyfit_test.cpp
- omnn/math/test/Modulo_test.cpp
- omnn/math/test/Product_test.cpp
- omnn/math/test/sh_test.cpp
- omnn/math/test/logic_test.cpp
- omnn/math/test/Stasis.cpp
- omnn/math/test/Sum_test.cpp
- omnn/math/test/MultiValues_test.cpp
- omnn/math/test/Radicals.cpp
- omnn/math/test/ts.cpp
- omnn/math/test/ActivationFunctionTests.cpp
- omnn/math/test/test_pi.cpp
- omnn/math/test/Exponentiation_test.cpp
- omnn/math/test/SchoolTasks.cpp
- omnn/math/test/08_System.cpp
- omnn/math/test/Integer_test.cpp
- omnn/math/test/TicTacToe.cpp
- omnn/extrapolator/test/test_extrapolator.cpp

## CI exclusion

- `.github/workflows/ubuntu.yml`: `ctest ... -E "ts"`
- `.github/workflows/macos.yml`: `ctest ... -E ts`

Remove exclusion only after the `ts` suite passes.

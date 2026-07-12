"Smoke test: exercise the freshly built gst interpreter — arithmetic, a
collection, a block, and Transcript output. Run by `make example`."
Transcript showCr: 'GNU Smalltalk is alive.'.
Transcript showCr: '3 + 4 = ', (3 + 4) printString.
Transcript showCr: '10 factorial = ', (10 factorial) printString.

| sum |
sum := (1 to: 100) inject: 0 into: [:a :b | a + b].
Transcript showCr: 'sum 1..100 = ', sum printString.

Transcript showCr: 'squares = ',
    ((1 to: 5) collect: [:n | n * n]) printString.

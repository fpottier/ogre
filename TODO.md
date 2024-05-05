* FlatUnionFind: add a count of the equivalence classes.

* FlatUnionFind: add a truly read-only variant of `find`,
  for use in concurrent accesses? (Maybe not necessary,
  if the read-only phase cannot see any non-representative points.)

* FlatUnionFind: add a compaction functor,
  creating a new UnionFind instance.

* FlatHashSet: do we need variants of `add` and `remove` which indicate which
  equivalent value was found?

* FlatHashSet: set up a benchmark. Compare with `Hashtbl`.

* FlatHashSet: determine whether it is worthwhile to get rid of the two sentinels,
  so as to avoid allocation in the `Data` case.

* FlatHashSet: determine whether the code can (should) be specialized to the case
  where elements are integers.

* FlatHashSet: implement a "Swiss table" variant where there is a metadata array
  on the side, whose entries can be read 8 by 8. Test. Benchmark. (But first,
  measure the average length of linear scans in the current FlatHashSet.)

* Benchmarks: accept command line parameters. Accept a "dry run" option,
  and print statistics in that mode.

* How can we avoid indirections caused by layers of abstraction?

* Define `RawVector` as a vector that does not keep track of its length
  (or default element), so it is just an array. Use it where possible.

* Do we really need `if debug then assert`? (If so, explain why, and use it
  consistently.)

* Should we compile with `-unsafe` in release mode?
  Or use `unsafe_{get,set}` in selected places?

* Avoid code duplication between `Vector` and `IntVector`?

* Benchmark big arrays versus ordinary arrays,
  for reading and for writing.

* Benchmark deferred rebuilding (Willsey et al.)
  versus eager rebuilding (Downey, Sethi, Tarjan).
  For eager rebuilding, the `pending` list should be a FIFO.

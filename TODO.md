* FlatUnionFind: add a count of the equivalence classes.

* FlatUnionFind: add a truly read-only variant of `find`,
  for use in concurrent accesses? (Maybe not necessary,
  if the read-only phase cannot see any non-representative points.)

* FlatUnionFind: add a compaction functor,
  creating a new UnionFind instance.

* FlatHashSet: set up a benchmark. Compare with `Hashtbl`.

* FlatHashSet: determine whether it is worthwhile to get rid of the two sentinels,
  so as to avoid allocation in the `Data` case.

* FlatHashSet: determine whether the code can (should) be specialized to the case
  where elements are integers.

* FlatHashSet: implement a "Swiss table" variant where there is a metadata array
  on the side, whose entries can be read 8 by 8. Test. Benchmark.

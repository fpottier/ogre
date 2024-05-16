# To Do

## FlatUnionFind

* Add a count of the equivalence classes.

* Add a truly read-only variant of `find`,
  for use in concurrent accesses? (Maybe not necessary,
  if the read-only phase cannot see any non-representative points.)

* Add a compaction functor,
  creating a new UnionFind instance.

## FlatHashSet

* Do we need a variant of `add` that indicates which
  equivalent value was found?

* Set up a benchmark. Compare with `Hashtbl`.

* Determine whether it is worthwhile to get rid of the two sentinels,
  so as to avoid allocation in the `Data` case.

* Determine whether the code can (should) be specialized to the case
  where elements are integers.

* Implement a "Swiss table" variant where there is a metadata array
  on the side, whose entries can be read 8 by 8. Test. Benchmark. (But first,
  measure the average length of linear scans in the current FlatHashSet.)

## Benchmarks

* Accept command line parameters. Accept a "dry run" option,
  and print statistics in that mode.

## General

* Move the definitions of `debug` and `debug_only` to `Profile`,
  and make sure that the generated code (in release mode) still
  looks good.

* How can we avoid indirections caused by layers of abstraction?

* Do we really need `if debug then assert`? (If so, explain why, and use it
  consistently.) Do we use `-noassert` in release mode? (I suppose not; we
  want to keep certain assertions.)

* The code should be tested not only in debug mode,
  but also in release mode,
  so as to detect incorrect uses of `debug_only()`.

* Should we compile with `-unsafe` in release mode?
  Or use `unsafe_{get,set}` in selected places?

* Toplevel: register printers of type `Format.formatter -> t -> unit`.

* In `Makefile.monolith`, offer a way of running random tests
  on multiple cores.

* Remove `TODOs` in the code and move them here, if they are worthwhile.

## Vectors

* Use some form of Gabriel's trick to allocate an uninitialized, unscanned
  array of integers. Benchmark unscanned arrays versus ordinary arrays.

* Avoid code duplication between `Vector` and `IntVector`?

* Instead of requiring a `default` element, require an `array_make` function.
  This could help address the previous point.

* Remove the use of bigarrays. They are slow.

## CongruenceClosure

* Implement a `diagnostics` function.
  Count the number of occasions where a dirty point is marked dirty again
  (i.e., work is saved).
  Count the total number of equations processed, points processed, etc.

* Can we process the pending points in an order that favors bottom-up
  computation and reduces the total amount of work? (Experiment with
  a priority queue, based on absolute indices. Benchmark.)
  Also, benchmark `process` versus `alt_process`.

* Document how duplicate elements can appear in parent lists (only when child
  classes are merged). Note that eliminating duplicates costs time and saves
  time, so it is not clear whether it is worthwhile. Note that a heuristic
  could be used (e.g., eliminate duplicates only once in a while). Benchmark.

* Decide whether parent lists should be immutable linked lists, mutable
  vectors, immutable sets, or mutable sets. Benchmark. (This is related
  to the previous item.)

* There is no way for the user to enumerate the inhabitants of a class that
  carry some structure. In other words, there is no way of enumerating the
  children of a class. Do we need this ability?

* Think about extensions of congruence closure:
  + support for injective functions? `f(x) = f(y) → x = y`
  + support for mutually exclusive functions? `f(x) = g(y) → False`
  + support for commutative functions? `f(x, y) = f(y, x)`
  + support for associative functions? (requires variable arity)
    (may be tolerable in congruence closure, but will explode when rewriting?)
  + support for contractive functions? `x = f(x) ∧ y = f(y) → x = y`

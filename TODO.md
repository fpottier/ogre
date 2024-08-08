# To Do

## FlatUnionFind

* Create a benchmark.

* Use `unsafe_get` and `unsafe_set` on vectors.

* Formulate `find` in such a way that the two base cases (point
  is root, parent is root) can be inlined into the caller.

* Add a count of the equivalence classes.

* Add a truly read-only variant of `find`,
  for use in concurrent accesses? (Maybe not necessary,
  if the read-only phase cannot see any non-representative points.)

## FlatHashSet

* In `remove`, try recreating the parameter `t` to overwrite
  the tombstones that we have just scanned without reading
  them again. Maybe even add a Boolean parameter to indicate
  whether there might exist further tombstones toward the
  left (initially true, then never true again).

* Benchmark more operations.

* Avoid repeatedly fetching `s.data`, `s.mask`, etc.

* The non-tail call from `search` to `mem` can be eliminated
  by defining a specialized version of `mem`. But first, add
  a benchmark for `add` in the presence of tombstones.

* There is also a non-tail call from `find_else_add` to `find`.

* Determine whether a Swiss table variant might be useful.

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
    (If so, check that all array accesses are indeed simplified,
     even when they take the form `A.set a i v`.)
  Or use `unsafe_{get,set}` in selected places?

* Toplevel: register printers of type `Format.formatter -> t -> unit`.

* In `Makefile.monolith`, offer a way of running random tests
  on multiple cores.

* Remove `TODOs` in the code and move them here, if they are worthwhile.

## CongruenceClosure

* Benchmark.

* Implement a `diagnostics` function.
  Count the number of occasions where a dirty point is marked dirty again
  (i.e., work is saved).
  Count the total number of equations processed, points processed, etc.

* Use `unsafe_get` and `unsafe_set` on vectors.

* (Important.) Benchmark the priority queue, compared to other strategies
  (priority queue with reverse ordering; FIFO ordering; LIFO ordering).
  Let the priority queue use `unsafe_get` and `unsafe_set`.

* Benchmark `process` versus `alt_process`.

* (Painful.) Are we certain that it is a good idea to let the union-find
  algorithm choose the survivor? Should we instead follow DST and decide that
  the survivor should be the point that has more parents? Benchmark.

* (Boring.) Decide whether parent lists should be immutable linked lists or
  mutable vectors or something else (ordered sets?). (Benchmark.)

* (Boring.) Measure the overhead of observers. Can it be optimized?

* We may need the ability to:
  + enumerate all classes;
  + enumerate the inhabitants of a class that have nonnull structure;
  + enumerate the inhabitants of a class that have head symbol `f`;
  + enumerate all classes where at least one inhabitant has head symbol `f`;
  + enumerate the parents of a class along `f/i`.

  Think about maintaining the sizes of these enumerations,
  as size information could be useful to choose a good variable ordering.

  Develop an observer API so that these auxiliary data structures can be
  maintained outside of the core congruence closure algorithm.

* We can use Bloom filters to over-approximate:
  + the set of function symbols for which class `x` is a parent;
  + the set of function symbols for which class `x` is a child.

* Think about extensions of congruence closure:
  + support for PERs? (check Sébastien Michelland's work)
  + support for injective functions? `f(x) = f(y) → x = y`
  + support for mutually exclusive functions? `f(x) = g(y) → False`
  + support for commutative functions? `f(x, y) = f(y, x)`
  + support for associative functions? (requires variable arity)
    (may be tolerable in congruence closure, but will explode when rewriting?)
  + support for contractive functions? `x = f(x) ∧ y = f(y) → x = y`

* Look at [Frédéric's implementation](https://github.com/let-def/grenier/blob/master/congre/congre.mli).

## Leapfrog Join

* Do we need a `union` combinator on iterators?

* Implement examples of trie iterators.
  - arity 1: `x ∈ X`, where the set `X` is represented by an ordinary (horizontal) iterator
    + construct a horizontal iterator for all classes
  - arity 2: `x = y` (equality over a set, by extension of an iterator of arity 1, representing this set)
  - arity 2: enumerate a set of pairs (stored in an OCaml set) with lexicographic ordering
  - arity 2: `q ∋ p`, class q contains point p (which has structure)
    + at level 1, must enumerate all classes
    + at level 2, must enumerate all inhabitants with nonnull structure

* Think about computing a variable ordering.
  + there exists one only if the graph is acyclic
  + one can always make it acyclic by inventing more variables (and equality constraints),
    but we probably do not want to do that?
  Think about computing the best variable ordering.
  + once ordering is found/decided, renumber the variables
    (apply reverse permutation when yielding an assignment)

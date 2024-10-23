let debug = true

(* -------------------------------------------------------------------------- *)

(* A variable is represented by an integer index in the range [0, n)
   where [n] is the number of variables. *)

type var =
  int

type vars =
  var list

(* -------------------------------------------------------------------------- *)

(* [is_increasing_nonempty x xs] determines whether the nonempty sequence
   of variables [x :: xs] is increasing. *)

let rec is_increasing_nonempty (x : var) (xs : vars) =
  match xs with
  | [] ->
      true
  | x' :: xs ->
      x < x' && is_increasing_nonempty x' xs

(* [is_increasing xs] determines whether the sequence of variables [xs] is
   increasing. *)

let is_increasing (xs : vars) =
  match xs with
  | [] ->
      true
  | x :: xs ->
      is_increasing_nonempty x xs

(* [occurs x xs] determines whether the variable [x] occurs in the
   sequence of variables [xs]. [xs] must be an increasing sequence. *)

let rec occurs x (xs : vars) =
  match xs with
  | [] ->
      false
  | x' :: xs ->
      x = x' ||
      x > x' && occurs x xs

(* -------------------------------------------------------------------------- *)

module Make (X : sig

  (* A predicate is an abstract symbol. *)
  type predicate

  (* A trie iterator enumerates [k]-tuples of keys.
     We refer to [k] as the arity of this iterator. *)

  type key
  val dummy    : key

  type iterator
  (* TODO
  val  get     : iterator -> key
  val move     : iterator -> unit
  val seek     : iterator -> key -> unit
  val finished : iterator -> bool
   *)
  val down     : iterator -> unit
  val   up     : iterator -> unit

  val foreach_intersect : iterator array -> (key -> unit) -> unit

  (* For each predicate of arity [k], we require the ability of
     creating a (fresh) trie iterator of arity [k]. This iterator
     enumerates the [k]-tuples that satisfy this predicate. *)
  val iterator : predicate -> iterator

  (* An atom is an application of a predicate to a number of variables.
     Following Veldhuizen, we require these variables to be distinct and
     to appear in order: that is, in an atom [A (pred, xs)], the list
     [xs] must be increasing. *)

  type atom =
    | A of predicate * vars

  (* A formula is a conjunction of atoms. *)

  type formula =
    | F of atom array

end) = struct
  open X

  let check (A (_pred, xs) : atom) =
    assert (is_increasing xs)

  let check (F atoms : formula) =
    Array.iter check atoms

  let occurs (x : var) (A (_pred, xs) : atom) =
    occurs x xs

  (* This is the leapfrog trie join algorithm. *)

  (* [solve n f yield] enumerates the satisfying assignments of the formula [f],
     which involves [n] variables. Each satisfying assignment, an [n]-tuple, is
     passed to the function [yield]. This function can read its argument and
     must not modify it. *)

  (* It is remarkable (and somewhat puzzling) that [solve] moves the trie
     iterators only vertically, using [up] and [down]. At each successive
     level, the leapfrog join algorithm (represented by the loop combinator
     [foreach_intersect]) is responsible for moving the trie iterators in
     the horizontal direction. *)

  let solve (n : int) (f : formula) (yield : key array -> unit) =
    assert (0 <= n);
    if debug then check f;
    let F atoms = f in
    (* Create one fresh trie iterator per predicate. *)
    let its = Array.map (function A (pred, _) -> iterator pred) atoms in
    (* For each variable [x], determine the set of atoms in which [x] occurs,
       and construct an array [a] of the corresponding iterators. Thus, for
       each variable [x], [a.(x)] is an array of iterators. *)
    let a : iterator array array =
      Array.init n @@ fun (x : var) ->
        ArrayExtra.filter_mapi (fun i atom ->
          if occurs x atom then Some its.(i) else None
        ) atoms
    in
    (* Create an array that holds the current assignment of each variable. *)
    let current : key array = Array.make n dummy in
    (* Now solve the variables, in order. This is a typical idiom, where the
       recursive function [solve] invokes itself in a loop. *)
    (* [solve x] assumes that in the array [current], the variables whose
       index is less than [x] have received an assignment. The rest of the
       array is garbage. *)
    let rec solve (x : var) =
      if x = n then
        (* All variables have received an assignment. We have found an
           [n]-tuple that satisfies the formula. *)
        yield current
      else begin
        (* The iterators that are relevant for [x] are stored in the array
           [a.(x)]. Instruct each of them to go down by one level. Then,
           enumerate the values of [x] on which they agree. (This is done via
           a leapfrog join.) For each such value [key], solve the remaining
           variables via a recursive call. *)
        let its = a.(x) in
        Array.iter down its;
        foreach_intersect its @@ begin fun key ->
          current.(x) <- key;
          solve (x + 1)
        end;
        Array.iter up its
      end
    in
    solve 0

end (* Make *)

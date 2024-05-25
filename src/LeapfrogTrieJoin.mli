type var =
  int

type vars =
  var list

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

end) : sig
  open X

  (**[solve n f yield] enumerates the satisfying assignments of the formula [f],
     which involves [n] variables. Each satisfying assignment, an [n]-tuple, is
     passed to the function [yield]. This function can read its argument and
     must not modify it. *)
  val solve : int -> formula -> (key array -> unit) -> unit

end

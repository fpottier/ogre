type var =
  int

type vars =
  var list

module Make (X : sig

  (**A key is an abstract element. *)
  type key

  (**[dummy] is an arbitrary key. *)
  val dummy    : key

  (**A predicate is an abstract symbol. A predicate of arity [k] is intended
     to represent a set of [k]-tuples of keys. By convention, the components
     of such a tuple are indexed from [1] to [k], inclusive. *)
  type predicate

  (**A trie iterator of arity [k] is capable of enumerating [k]-tuples of
     keys. A trie iterator has a current level, which is comprised between 0
     and [k], inclusive. When the current level is [i], the tuple components
     whose index is less than [i] are fixed, and the iterator can be used to
     iterate horizontally, that is, to enumerate all possible values of the
     [i]-th tjuple component. *)
  type iterator

  (**If [pred] is a predicate of arity [k], then [iterator pred] returns a
     fresh trie iterator, also of arity [k], which can enumerate the tuples
     that satisfy the predicate [pred]. This trie iterator initially has
     current level 0. *)
  val iterator : predicate -> iterator

  (**[down it] increments the current level of the trie iterator [it]. If the
     current level was [i], then the [i]-th tuple component becomes fixed, and
     the trie iterator becomes ready to enumerate all possibles values of the
     [i+1]-th tuple component. *)
  val down     : iterator -> unit

  (**[up it] decrements the current level of the trie iterator [it]. If the
     current level was [i+1], then [i]-th tuple component becomes no longer
     fixed, and the trie iterator becomes ready to continue enumerating all
     possible values of the [i]-th tuple component. *)
  val   up     : iterator -> unit

  (**[foreach_intersect its] enumerates the keys that inhabit the intersection
     of the iterators [its]. *)
  val foreach_intersect : iterator array -> (key -> unit) -> unit

end) : sig
  open X

  (* An atom is an application of a predicate to a number of variables.
     Following Veldhuizen, we require these variables to be distinct and
     to appear in order: that is, in an atom [A (pred, xs)], the list
     [xs] must be increasing. *)

  type atom =
    | A of predicate * vars

  (* A formula is a conjunction of atoms. *)

  type formula =
    | F of atom array

  (**[solve n f yield] enumerates the satisfying assignments of the formula [f],
     which involves [n] variables. Each satisfying assignment, an [n]-tuple, is
     passed to the function [yield]. This function can read its argument and
     must not modify it. *)
  val solve : int -> formula -> (key array -> unit) -> unit

end

(**This module offers iterators over increasing sequences, as described
   by Veldhuizen in the paper "Leapfrog Triejoin: A Simple, Worst-Case
   Optimal Join Algorithm". *)

(**An iterator produces a sequence of elements (or keys) in increasing order.
   An iterator either points to a certain element of the sequence (then, we
   call this element the current key) or points past the last element of the
   sequence (then, we say that the iterator is finished). An iterator has
   mutable internal state: [move] and [seek] update its internal state. *)
type 'key iterator = {

  get      : unit -> 'key;
  (**[get()] assumes that the iterator is not finished, and returns its
     current key. *)

  move     : unit -> unit;
  (**[move()] assumes that the iterator is not finished, and moves it to the
     next key in the sequence. If the current key was the last key, then the
     iterator becomes finished. *)

  seek     : 'key -> unit;
  (**[seek key] assumes that the iterator is not finished, and assumes that
     [get() <= key] holds. It moves the iterator forward by skipping all keys
     that are strictly less than [key]. In other words, it moves the iterator
     forward until either the iterator is finished or [key <= get()] holds.
     (We write [<=] to denote the order that this iterator obeys.) *)

  finished : unit -> bool;
  (**[finished()] indicates whether the iterator is finished. *)

}

(**The functor [Make] expects an ordered type of keys. *)
module Make (E : sig
  type t
  val compare : t -> t -> int
end)
: sig

  (**The type of keys. *)
  type key = E.t

  (**[empty] is an iterator on the empty sequence. This iterator is immutable.
     It is finished, so its [finished] method always returns [true]; calling
     its [get], [move], or [seek] methods is not permitted. *)
  val empty : 'key iterator

  (**[singleton x] returns a fresh iterator for the singleton sequence whose
     sole element is [x]. *)
  val singleton : key -> key iterator

  (**[intersect its] returns a fresh iterator for the intersection of the
     sequences described by the iterators in the array [its]. The length of the
     array [its] must be nonzero. The ownership of the iterators in the array
     [its] is consumed, so these iterators must no longer be directly queried;
     instead, the iterator returned by [intersect] must be queried. *)
  val intersect : key iterator array -> key iterator

end

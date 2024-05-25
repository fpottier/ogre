(**This module offers iterators over increasing sequences, as described
   by Veldhuizen in the paper "Leapfrog Triejoin: A Simple, Worst-Case
   Optimal Join Algorithm". *)

(**An iterator produces a sequence of elements (or keys) in increasing order.
   (No element can be repeated.) An iterator either points to a certain
   element of the sequence (then, we call this element the current key) or
   points past the last element of the sequence (then, we say that the
   iterator is finished). An iterator has mutable internal state: [move] and
   [seek] update its internal state. *)
type 'key iterator = {

  _get      : unit -> 'key;
  (**[get()] assumes that the iterator is not finished, and returns its
     current key. *)

  _move     : unit -> unit;
  (**[move()] assumes that the iterator is not finished, and moves it to the
     next key in the sequence. If the current key was the last key, then the
     iterator becomes finished. *)

  _seek     : 'key -> unit;
  (**[seek key] assumes that the iterator is finished or that [get() <= key]
     holds. It moves the iterator forward by skipping all keys that are
     strictly less than [key]. In other words, it moves the iterator forward
     until either the iterator is finished or [key <= get()] holds. (We write
     [<=] to denote the order that this iterator obeys.) *)

  _finished : unit -> bool;
  (**[finished()] indicates whether the iterator is finished. *)

}

(**[get it] is (recommended) sugar for [it._get()]. *)
val  get : 'key iterator -> 'key

(**[move it] is (recommended) sugar for [it._move()]. *)
val move : 'key iterator -> unit

(**[seek it key] is (recommended) sugar for [it._seek key]. *)
val seek : 'key iterator -> 'key -> unit

(**[finished it] is (recommended) sugar for [it._finished()]. *)
val finished : 'key iterator -> bool

(**An [iter] function yields a sequence of keys by passing them to the
   [yield] function that it receives as an argument. *)
type 'key iter =
  ('key -> unit) -> unit

(**[foreach it] converts the iterator [it] to an [iter] function (which can be
   used only once). In other words, [foreach it yield] runs the iterator [it]
   and passes each element to the function [yield]. *)
val foreach : 'key iterator -> 'key iter

(**[elements iter] runs the producer [iter] and returns a list of its
   elements. *)
val elements : 'key iter -> 'key list

(**The functor [Make] expects an ordered type of keys. *)
module Make (E : sig
  type t
  val compare : t -> t -> int
end)
: sig

  (**The type of keys. *)
  type key = E.t

  (**[empty] is an iterator on the empty sequence. This iterator is immutable.
     It is finished, so its [finished] method always returns [true] and its
     [seek] method has no effect. Calling its [get] or [move] methods is not
     permitted. *)
  val empty : 'key iterator

  (**[singleton x] returns a fresh iterator for the singleton sequence whose
     sole element is [x]. *)
  val singleton : key -> key iterator

  (**[init n f] returns a fresh iterator over an increasing sequence of length
     [n] whose elements are [f 0], [f 1], ..., [f (n-1)]. The length [n] must
     be nonnegative. The sequence [f 0], [f 1], ..., [f (n-1)] must be
     increasing. (In particular, no element must be repeated.) The function
     [f] can be called several times at each index [i] during the iterator's
     life time; it should be cheap. *)
  val init : int -> (int -> key) -> key iterator

  (**[of_sorted_array a] returns a fresh iterator over the sequence of the
     elements of the array [a]. The array [a] must be sorted in increasing
     order. (In particular, no element must be repeated.) The array can be
     accessed (for reading) by the iterator during the iterator's life time;
     while the iterator is active, the array [a] must not be modified. *)
  val of_sorted_array : key array -> key iterator

  (**[intersect its] returns a fresh iterator for the intersection of the
     sequences described by the iterators in the array [its].

     The length of the array [its] must be nonzero. The iterators in the array
     [its] must be pairwise distinct and unowned.

     While this iterator is active, the iterators in the array [its] must not
     be used; they become owned by this iterator. The array [its] also must
     not be used.

     Once this iterator is thrown away, the iterators in the array [its] can
     be used again; they have been moved, and exactly one of them is finished.
     The array [its] can also be used again; a permutation has been applied to
     it. *)
  val intersect : key iterator array -> key iterator

  (**[foreach_intersect its yield] is equivalent to, and slightly more
     efficient than, [foreach (intersect its) yield]. In other words, it
     applies the function [yield] in turn to each element in the intersection
     of the sequences described by the iterators in the array [its].

     The length of the array [its] must be nonzero. The iterators in the array
     [its] must be pairwise distinct and unowned.

     While iteration is ongoing, the iterators in the array [its] must not be
     used. The array [its] also must not be used.

     Once iteration is over, the iterators in the array [its] can be used
     again; they have been moved, and exactly one of them is finished. The
     array [its] can also be used again; a permutation has been applied to
     it. *)
  val foreach_intersect : key iterator array -> key iter

end

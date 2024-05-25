let debug = true (* TODO *)

(* -------------------------------------------------------------------------- *)

(* A record type for iterators. *)

type 'key iterator = {
   _get     : unit -> 'key;
  _move     : unit -> unit;
  _seek     : 'key -> unit;
  _finished : unit -> bool;
}

(* Accessor functions for the record fields. *)

let[@inline] get it =
  it._get()

let[@inline] move it =
  it._move()

let[@inline] seek it x =
  it._seek x

let[@inline] finished it =
  it._finished()

let[@inline] unfinished it =
  not (finished it)

(* -------------------------------------------------------------------------- *)

(* A type for [iter] functions. *)

type 'key iter =
  ('key -> unit) -> unit

(* -------------------------------------------------------------------------- *)

(* This converts an iterator to an [iter] function. *)

let foreach (it : 'key iterator) (yield : 'key -> unit) : unit =
  while unfinished it do
    yield (get it);
    move it
  done

(* This converts an [iter] function to a list of elements. *)

let elements (iter : 'key iter) : 'key list =
  let keys = ref [] in
  iter (fun key -> keys := key :: !keys);
  List.rev !keys

(* -------------------------------------------------------------------------- *)

(* The combinators that construct iterators are grouped inside a functor,
   which is parameterized over a total order on keys. *)

module Make (E : sig
  type t
  val compare : t -> t -> int
end)
= struct

type key =
  E.t

module E = struct

  let[@inline] (=) key1 key2 =
    E.compare key1 key2 = 0

  let[@inline] (<) key1 key2 =
    E.compare key1 key2 < 0

  let[@inline] (<=) key1 key2 =
    E.compare key1 key2 <= 0

end

(* -------------------------------------------------------------------------- *)

(* Although [empty] does not need [compare], we define [empty] inside the
   functor [Make], for simplicity. *)

let empty : 'key iterator =
  let  _get () = assert false
  and _move () = assert false
  and _seek _  = ()
  and _finished () = true in
  { _get; _move; _seek; _finished }

(* The iterator produced by [singleton x] maintains one bit of mutable
   internal state, [shot]. *)

let singleton (x : 'key) : 'key iterator =
  let shot = ref false in
  let  _get () = assert (not !shot); x
  and _move () = assert (not !shot); shot := true
  and _seek y  = if (not !shot) && E.(x < y) then shot := true
  and _finished () = !shot in
  { _get; _move; _seek; _finished }

(* -------------------------------------------------------------------------- *)

(* An efficient iterator can be easily constructed out of an increasing
   sequence that is explicitly given (either as a sorted array, or as a
   pair of a length [n] and an accessor function [xs]). *)

(* [seek] runs in time O(log n). As suggested by Gerth Stølting Brodal in
   "Finger Search Trees", it uses an exponential search, followed with a binary
   search. The binary search alone is enough to ensure that the worst-case
   complexity of one [seek] is O(log n). The exponential search improves this
   worst-case complexity as follows: if the desired key lies at distance [d]
   from the current position then [seek] runs in time O(log d). *)

let init (n : int) (xs : int -> key) : key iterator =
  let open struct

    (* A mutable integer field stores the iterator's current index. *)
    let current = ref 0

    let[@inline] _finished () =
      !current = n

    let[@inline] unfinished () =
      !current < n

    let _get () =
      assert (unfinished());
      xs !current

    let _move () =
      assert (unfinished());
      incr current

    (* [search key i j] searches for the key [key] within the nonempty
       interval of [i] to [j], both included. It returns the first index
       within this interval where [key] is reached or exceeded. The
       precondition [xs i <= key <= xs j] guarantees that this index exists.
       This is the binary search. *)

    let rec search key i j =
      if debug then assert (i <= j);
      if debug then assert E.(xs i <= key);
      if debug then assert E.(key <= xs j);
      if i = j then
        (* If the range has length 1, then we are done. *)
        i
      else
        (* Otherwise, split the range of [i] to [j] into two disjoint and
           nonempty ranges, from [i] to [m] and from [m + 1] to [j]. *)
        let m = (i + j) / 2 in
        if debug then assert (i <= m);
        if debug then assert (m + 1 <= j);
        if E.(key <= xs m) then
          search key i m
        else if E.(xs (m + 1) <= key) then
          search key (m + 1) j
        else
          (* [key] lies between the keys [xs m] and [xs (m + 1)]. This implies
             that [key] does not appear in the sequence. Therefore, the correct
             result is [m + 1]. *)
          m + 1

    (* [scan key i j step] requires [i <= j < n] and [xs i <= key].

       [scan] performs an exponential search towards the right.

       If it can find an index [j'] such that [j <= j' < n] and [key <= xs j'],
       then [search] is used to search (within a suitable range) for the index
       where [key] is first reached or exceeded, and the iterator is advanced
       to this index.

       Otherwise, the iterator becomes finished. *)

    let rec scan key i j step =
      if debug then assert (i <= j);
      if debug then assert (j < n);
      if debug then assert E.(xs i <= key);
      if E.(key <= xs j) then
        (* The desired key has been reached or exceeded. A binary search is
           now required in the range of [i] to [j], included. *)
        current := search key i j
      else begin
        (* We have [xs j < key]. The desired key has not been reached yet. *)
        if j < n - 1 then
          (* Look further. The search window moves towards the right and doubles
             in width, subject to the constraint that the new value of [j] must
             still satisfy [j < n]. *)
          scan key j (min (j + step) (n - 1)) (2 * step)
        else
          (* It is impossible to look further. The desired key cannot be
             reached. The iterator now becomes finished. No binary search
             is necessary. *)
          current := n
      end

    let _seek key =
      if unfinished() then begin
        assert E.(_get() <= key);
        (* Begin scanning at [!current] with a window of width 1. *)
        let i = !current in
        let j = i
        and step = 1 in
        scan key i j step
      end

  end in
  { _get; _move; _seek; _finished }

let of_sorted_array (a : key array) : key iterator =
  let n = Array.length a in
  init n (fun i -> Array.get a i)

(* -------------------------------------------------------------------------- *)

(* Veldhuizen's leapfrog join algorithm is used to compute a k-ary join,
   that is, the intersection of [k] iterators. *)

(* We follow Veldhuizen's pseudocode. The algorithm is eager: that is, each
   element of the join is computed one step ahead of time, before it is
   demanded by the client. If this is a problem, then an explicit [delay]
   combinator can be used. *)

module LeapfrogJoin (X : sig
  val its : key iterator array
end) = struct
  open X

  type index = int

  let k = Array.length its

  (* If [k] is 0, this code does not work. If [k] is 1, it does work, but is
     pointless. *)
  let () =
    if debug then assert (k > 1)

  (* One mutable Boolean field is used to record whether this iterator is
     finished. We maintain the following invariant: if any iterator in the
     array [its] is finished, then the join is finished, that is, [!exhausted]
     is [true]. *)
  let exhausted : bool ref =
    ref (Array.exists finished its)

  (* One mutable integer field is used to hold the index of the iterator that
     is currently known to have the minimum key. We maintain the following
     invariant: the iterator array, starting at index [!p] and considered as a
     circular array, is sorted (by key). *)
  let p : index ref =
    ref 0

  (* [prev i] is the index that comes before index [i] in the circular array. *)
  let[@inline] prev (i : index) : index =
    (i + k - 1) mod k

  (* [next i] is the index that follows index [i] in the circular array. *)
  let[@inline] next (i : index) : index =
    (i + 1) mod k

  (* [minimum()] is the minimum key among the current keys of all iterators in
     the array [its]. *)
  let[@inline] minimum () : key =
    get its.(!p)

  (* [maximum()] is the maximum key among the current keys of all iterators in
     the array [its]. *)
  let[@inline] maximum () : key =
    get its.(prev !p)

  (* We say that the join iterator is stable if either [!exhausted] is true or
     all iterators are positioned at the same key. *)

  (* [search] assumes that no iterator in the array [its] is finished. It
     moves certain iterators forward, without skipping any element of the
     intersection, until the join iterator is stable. *)
  let rec search () : unit =
    (* Precondition: no iterator is finished. *)
    if debug then assert (not !exhausted);
    if debug then assert (Array.for_all unfinished its);
    (* Look at the iterator [it] that is currently most far behind. Read its
       key, which is the minimum key [min]. *)
    let it = its.(!p) in
    let min = get it in
    (* Read the maximum key [max]. *)
    let max = maximum() in
    (* Test whether the keys [min] and [max] coincide. *)
    if E.(min = max) then begin
      (* If they coincide, then all iterators in the array [its] are currently
         at this key. Thus, the join iterator is stable. Stop. *)
      let aligned it = E.(get it = min) in
      if debug then assert (Array.for_all aligned its)
    end
    else begin
      (* Otherwise, move the iterator [it] so that it reaches the key [max] or
         a greater key. Then, repair our current state. *)
      seek it max;
      repair it
    end

  and repair it : unit =
    if debug then assert (it == its.(!p));
    (* Incrementing [p] repairs the second invariant. *)
    p := next !p;
    (* If [it] becomes finished, then the join itself becomes finished,
       therefore stable. Otherwise, continue searching. *)
    if finished it then exhausted := true else search()

  (* At initialization time, sort the iterators according to their first key.
     This establishes the second invariant. (Thereafter, the array is no
     longer modified.) Then, call [search], ensuring that the join becomes
     stable. *)
  let () =
    if not !exhausted then begin
      let compare it1 it2 = compare (get it1) (get it2) in
      Array.sort compare its;
      search()
    end

  (* The public functions maintain the invariant that the join is stable. *)

  let[@inline] stable () =
    !exhausted || E.(minimum() = maximum())

  (* Public functions. *)

  let _finished () : bool =
    !exhausted

  let _get () : key =
    assert (not !exhausted);
    if debug then assert (stable());
    minimum()

  let _move () : unit =
    assert (not !exhausted);
    if debug then assert (stable());
    (* Ask the current minimal iterator to move, then repair.  *)
    let it = its.(!p) in
    move it;
    repair it

  let _seek key : unit =
    if not !exhausted then begin
      if debug then assert (stable());
      assert E.(minimum() <= key);
      (* Ask the current minimal iterator to seek [key], then repair.  *)
      let it = its.(!p) in
      seek it key;
      repair it
    end

  (* Group the public functions to form an iterator. *)

  let iterator : key iterator =
    { _get; _move; _seek; _finished }

end

(* Package the above functor as a function, [intersect]. *)

let intersect (its : key iterator array) : key iterator =
  let k = Array.length its in
  assert (k > 0);
  if k = 1 then
    (* The case [k = 1] is trivial. *)
    its.(0)
  else
    let module J = LeapfrogJoin (struct let its = its end) in
    J.iterator

(* -------------------------------------------------------------------------- *)

(* Veldhuizen's leapfrog join algorithm can also be expressed directly in a
   form where the producer (the join algorithm itself) is in control; that is,
   as an [iter] function, as opposed to an iterator. *)

(* In comparison with the above version, where the consumer is in control, the
   code is shorter and simpler. The mutable variables [exhausted] and [p]
   disappear. Some arithmetic operations and an array access are saved. *)

let foreach_intersect (its : key iterator array) (yield : key -> unit) =
  let k = Array.length its in
  assert (k > 0);
  if k = 1 then
    foreach its.(0) yield
  else if not (Array.exists finished its) then
    (* Sort the iterator array. *)
    let compare it1 it2 = compare (get it1) (get it2) in
    Array.sort compare its;
    (* We maintain the following loop invariant: *)
    (* - no iterator is finished; *)
    (* - [p] is the index of the iterator with minimum key; *)
    (* - [pit] is the previous iterator, that is, the
         iterator with maximum key. *)
    let rec search p pit =
      let it = its.(p) in
      let min = get it in
      let max = get pit in
      if E.(min = max) then (yield min; move it) else seek it max;
      if unfinished it then
        search ((p + 1) mod k) it
    in
    search 0 its.(k - 1)

(* -------------------------------------------------------------------------- *)

end (* Make *)

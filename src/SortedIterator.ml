let debug = true (* TODO *)

(* -------------------------------------------------------------------------- *)

(* A record type for iterators. *)

type 'key iterator = {
   get     : unit -> 'key;
  move     : unit -> unit;
  seek     : 'key -> unit;
  finished : unit -> bool;
}

(* Accessor functions for the record fields. *)

let[@inline] _get it =
  it.get()

let[@inline] _move it =
  it.move()

let[@inline] _seek it x =
  it.seek x

let[@inline] _finished it =
  it.finished()

let[@inline] unfinished it =
  not (_finished it)

(* -------------------------------------------------------------------------- *)

(* A type for [iter] functions. *)

type 'key iter =
  ('key -> unit) -> unit

(* -------------------------------------------------------------------------- *)

(* This converts an iterator to an [iter] function. *)

let foreach (it : 'key iterator) (yield : 'key -> unit) : unit =
  while unfinished it do
    yield (_get it);
    _move it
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
  let  get () = assert false
  and move () = assert false
  and seek _  = ()
  and finished () = true in
  { get; move; seek; finished }

(* The iterator produced by [singleton x] maintains one bit of mutable
   internal state, [shot]. *)

let singleton (x : 'key) : 'key iterator =
  let shot = ref false in
  let  get () = assert (not !shot); x
  and move () = assert (not !shot); shot := true
  and seek y  = if (not !shot) && E.(x < y) then shot := true
  and finished () = !shot in
  { get; move; seek; finished }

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

    let[@inline] finished () =
      !current = n

    let[@inline] unfinished () =
      !current < n

    let get () =
      assert (unfinished());
      xs !current

    let move () =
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

    let seek key =
      if unfinished() then begin
        assert E.(get() <= key);
        (* Begin scanning at [!current] with a window of width 1. *)
        let i = !current in
        let j = i
        and step = 1 in
        scan key i j step
      end

  end in
  { get; move; seek; finished }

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
     array [its] is finished, then the join is finished, that is, [!finished]
     is [true]. *)
  let finished : bool ref =
    ref (Array.exists _finished its)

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
    _get its.(!p)

  (* [maximum()] is the maximum key among the current keys of all iterators in
     the array [its]. *)
  let[@inline] maximum () : key =
    _get its.(prev !p)

  (* We say that the join iterator is stable if either [finished] is true or
     all iterators are positioned at the same key. *)

  (* [search] assumes that no iterator in the array [its] is finished. It
     moves certain iterators forward, without skipping any element of the
     intersection, until the join iterator is stable. *)
  let rec search () : unit =
    (* Precondition: no iterator is finished. *)
    if debug then assert (not !finished);
    if debug then assert (Array.for_all unfinished its);
    (* Look at the iterator [it] that is currently most far behind. Read its
       key, which is the minimum key [min]. *)
    let it = its.(!p) in
    let min = _get it in
    (* Read the maximum key [max]. *)
    let max = maximum() in
    (* Test whether the keys [min] and [max] coincide. *)
    if E.(min = max) then begin
      (* If they coincide, then all iterators in the array [its] are currently
         at this key. Thus, the join iterator is stable. Stop. *)
      let aligned it = E.(_get it = min) in
      if debug then assert (Array.for_all aligned its)
    end
    else begin
      (* Otherwise, move the iterator [it] so that it reaches the key [max] or
         a greater key. Then, repair our current state. *)
      _seek it max;
      repair it
    end

  and repair it : unit =
    if debug then assert (it == its.(!p));
    (* Incrementing [p] repairs the second invariant. *)
    p := next !p;
    (* If [it] becomes finished, then the join itself becomes finished,
       therefore stable. Otherwise, continue searching. *)
    if _finished it then finished := true else search()

  (* At initialization time, sort the iterators according to their first key.
     This establishes the second invariant. (Thereafter, the array is no
     longer modified.) Then, call [search], ensuring that the join becomes
     stable. *)
  let () =
    if not !finished then begin
      let compare it1 it2 = compare (_get it1) (_get it2) in
      Array.sort compare its;
      search()
    end

  (* The public functions maintain the invariant that the join is stable. *)

  let[@inline] stable () =
    !finished || E.(minimum() = maximum())

  let[@inline] unfinished () =
    not !finished

  (* Public functions. *)

  let finished () : bool =
    !finished

  let get () : key =
    assert (unfinished());
    if debug then assert (stable());
    minimum()

  let move () : unit =
    assert (unfinished());
    if debug then assert (stable());
    (* Ask the current minimal iterator to move, then repair.  *)
    let it = its.(!p) in
    _move it;
    repair it

  let seek key : unit =
    if unfinished() then begin
      if debug then assert (stable());
      assert E.(minimum() <= key);
      (* Ask the current minimal iterator to seek [key], then repair.  *)
      let it = its.(!p) in
      _seek it key;
      repair it
    end

  (* Group the public functions to form an iterator. *)

  let iterator : key iterator =
    { finished; get; move; seek }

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

let foreach_intersect (its : key iterator array) (yield : key -> unit) =
  let k = Array.length its in
  assert (k > 0);
  let[@inline] next i = (i + 1) mod k in
  if k = 1 then
    foreach its.(0) yield
  else if not (Array.exists _finished its) then begin
    (* Sort the iterator array. *)
    let compare it1 it2 = compare (_get it1) (_get it2) in
    Array.sort compare its;
    (* We maintain the following loop invariant: *)
    (* - no iterator is finished; *)
    (* - [p] is the index of the iterator with minimum key; *)
    (* - [pp] is the previous index, so is the index of the
         iterator with maximum key; [next pp] is [p]. *)
    let rec search pp p =
      if debug then assert (Array.for_all unfinished its);
      if debug then assert (next pp = p);
      let it = its.(p) in
      let min = _get it in
      let max = _get its.(pp) in
      if E.(min = max) then begin
        let aligned it = E.(_get it = min) in
        if debug then assert (Array.for_all aligned its);
        yield min;
        _move it
      end
      else
        _seek it max;
      if unfinished it then
        search p (next p)
    in
    search (k - 1) 0
  end

(* -------------------------------------------------------------------------- *)

end (* Make *)

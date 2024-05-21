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
  and seek _  = assert false
  and finished () = true in
  { get; move; seek; finished }

(* The iterator produced by [singleton x] maintains one bit of mutable
   internal state, [shot]. *)

let singleton (x : 'key) : 'key iterator =
  let shot = ref false in
  let  get () = assert (not !shot); x
  and move () = assert (not !shot); shot := true
  and seek y  = assert (not !shot); if E.(x < y) then shot := true
  and finished () = !shot in
  { get; move; seek; finished }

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

  let[@inline] unfinished_and_stable () =
    assert (not !finished);
    if debug then assert E.(minimum() = maximum())

  (* Public functions. *)

  let finished () : bool =
    !finished

  let get () : key =
    unfinished_and_stable();
    minimum()

  let move () : unit =
    unfinished_and_stable();
    (* Ask the current minimal iterator to move, then repair.  *)
    let it = its.(!p) in
    _move it;
    repair it

  let seek key : unit =
    unfinished_and_stable();
    assert E.(minimum() <= key);
    (* Ask the current minimal iterator to seek [key], then repair.  *)
    let it = its.(!p) in
    _seek it key;
    repair it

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

end (* Make *)

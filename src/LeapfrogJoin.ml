module Make (E : sig
  type t
  val compare : t -> t -> int
end)
= struct

type key =
  E.t

let compare =
  E.compare

let[@inline] equal key1 key2 =
  compare key1 key2 = 0

type iterator = <
  get      : key ;
  move     : unit;
  seek     : key -> unit;
  finished : bool;
>

class leapfrog (its : iterator array) = object (self)

  val k = Array.length its

  val mutable finished : bool =
    (* If any iterator is finished, we are finished. *)
    Array.exists (fun it -> it#finished) its

  val mutable p : int = 0
    (* Invariant: the iterator array, starting at index [p] and
       considered as a circular array, is sorted (by key). Thus
       [its.(p)#get] is the minimum key, and [its.(self#prev p)#get]
       is the maximum key. *)

  method private prev i =
    (i + k - 1) mod k

  method private next i =
    (i + 1) mod k

  method private minimum : key =
    its.(p)#get

  method private maximum : key =
    its.(self#prev p)#get

  method private search : unit =
    (* [search] assumes that no iterator is finished. *)
    assert (Array.for_all (fun it -> not it#finished) its);
    let it = its.(p) in
    let minimum = it#get in
    let maximum = self#maximum in
    if equal minimum maximum then ()
    else begin
      (* Move the iterator [it] so that it reaches (at least) the key
         [maximum]. If this iterator is finished, then we are finished;
         the intersection is empty. Otherwise, continue searching. *)
      it#seek maximum;
      p <- (p + 1) mod k;
      if it#finished then finished <- true else self#search
    end;
    (* [search] guarantees that either [finished] is true or all iterators
       are positioned at the same key: that is, the minimum and maximum
       keys coincide. *)
    assert (finished || Array.for_all (fun it -> equal it#get self#minimum) its)

  initializer
    if not finished then begin
      (* Sort the iterator according to their first key.
         This establishes the invariant.
         Thereafter, the array is no longer modified. *)
      Array.sort (fun it1 it2 -> compare it1#get it2#get) its;
      self#search
    end

  (* Public methods. *)

  method finished : bool =
    finished

  method get : key =
    assert (not finished);
    assert (self#minimum = self#maximum);
    self#minimum

  method move : unit =
    assert (not finished);
    let it = its.(p) in
    it#move;
    if it#finished then finished <- true else self#search

  method seek key : unit =
    assert (not finished);
    assert (compare self#get key <= 0);
    let it = its.(p) in
    it#seek key;
    p <- (p + 1) mod k;
    if it#finished then finished <- true else self#search

end

let join its : iterator =
  new leapfrog its

end

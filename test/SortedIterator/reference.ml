(* A reference implementation of sorted iterators. *)

(* This reference implementation keeps track of ownership at runtime.
   A Boolean flag (owned/unowned) suffices. We need this information
   because many operations require an unowned iterator, or an array of
   unowned and separate iterators. *)

type 'key iterator = {
  (* The remaining elements. *)
  mutable remaining : 'key list;
  (* Is this iterator owned?. *)
  mutable owned : bool;
}

module Make (E : sig
  type t
  val compare : t -> t -> int
end) = struct

  let elements it =
    let xs = it.remaining in
    it.remaining <- [];
    xs

  let get it =
    match it.remaining with
    | [] ->
        assert false
    | x :: _ ->
        x

  let move it =
    match it.remaining with
    | [] ->
        assert false
    | _ :: xs ->
        it.remaining <- xs

  let rec seek it key =
    match it.remaining with
    | [] ->
        ()
    | x :: xs ->
        if E.compare x key < 0 then begin
          it.remaining <- xs;
          seek it key
        end

  let finished it =
    match it.remaining with
    | [] ->
        true
    | _ :: _ ->
        false

  let unfinished it =
    not (finished it)

  let create xs =
    { remaining = xs; owned = false }

  let empty () =
    create []

  let singleton x =
    create [x]

  let of_sorted_array xs =
    create (Array.to_list xs)

  let rec list_intersect2 xs1 xs2 =
    match xs1, xs2 with
    | [], _
    | _, [] ->
        []
    | x1 :: rest1, x2 :: rest2 ->
        let c = E.compare x1 x2 in
        if c = 0 then
          x1 :: list_intersect2 rest1 rest2
        else if c < 0 then
          list_intersect2 rest1 xs2
        else
          list_intersect2 xs1 rest2

  let set_parent it _parent =
    assert (not it.owned);
    it.owned <- true

  let intersect2 it1 it2 =
    let it = create (list_intersect2 it1.remaining it2.remaining) in
    set_parent it1 it;
    set_parent it2 it;
    it

  let rec intersect i its =
    let k = Array.length its in
    assert (0 < k);
    if i + 1 = k then
      its.(i)
    else
      intersect2 its.(i) (intersect (i + 1) its)

  let intersect its =
    intersect 0 its

  let separate it1 it2 =
    assert (not it1.owned);
    assert (not it2.owned);
    it1 != it2

  let unowned it =
    not it.owned

  let unowned_array its =
    Array.for_all unowned its

  (* If [it1] is unowned and every iterator in [its2] is unowned and
     [it1] is separate (distinct) from every iterator in [its2] then
     it is permitted to prepend [it1] in front of the array [its2],
     yielding a new array. Otherwise, building such an array would be
     pointless, as it would not be a suitable argument to [intersect]. *)
  let may_cons it1 its2 =
    unowned it1 &&
    unowned_array its2 &&
    Array.for_all (separate it1) its2

end

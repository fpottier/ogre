(* Loosely inspired by Willsey et al.'s
   pseudo-code (POPL 2021, Figure 4). *)

module type STRUCTURE = sig
  type 'a t
  val none  : 'a t
  val hash  : ('a -> int) -> ('a t -> int)
  val equal : ('a -> 'a -> bool) -> ('a t -> 'a t -> bool)
  val iter  : ('a -> unit) -> 'a t -> unit
  val map   : ('a -> 'b) -> 'a t -> 'b t
end

module Make (Structure : STRUCTURE) () = struct

(* -------------------------------------------------------------------------- *)

module U =
  FlatUnionFind.Make()

type point =
  U.point

type index =
  int

let[@inline] index (x : point) : index =
  (x : point :> index)

type structure =
  point Structure.t

module S = struct

  let structure =
    Vector.create Structure.none

  let[@inline] length () =
    Vector.length structure

  let[@inline] hash (s : structure) =
    Structure.hash index s

  let[@inline] equal (s1 : structure) (s2 : structure) =
    Structure.equal U.equal s1 s2

  let[@inline] get (x : point) : structure =
    Vector.get structure (index x)

(* TODO
  let[@inline] set (x : point) (s : structure) =
    Vector.set structure (index x) s
 *)

  let[@inline] push (s : structure) =
    Vector.push structure s

  let[@inline] drop () =
    Vector.drop structure

end

module V = struct

  type t =
    point

  let[@inline] hash (x : point) =
    S.hash (S.get x)

  let[@inline] equal (x1 : point) (x2 : point) =
    S.equal (S.get x1) (S.get x2)

end

module H = struct

  include FlatHashSet.Make(V)

  let h : set =
    create()

  let[@inline] find (x : point) : point =
    find h x

  let[@inline] add_absent (x : point) : unit =
    add_absent h x

end

module Parent = struct

  (* TODO what list data structure for parent lists? *)

  let parent =
    Vector.create []

  let[@inline] length () =
    Vector.length parent

  let[@inline] push () =
    Vector.push parent []

  let[@inline] get (x : point) : point list =
    Vector.get parent (index x)

  let[@inline] set (x : point) (parents : point list) =
    Vector.set parent (index x) parents

  let[@inline] add (x : point) (parent : point) =
    set x (parent :: get x)

end

module Pending = struct

  let pending =
    U.Vector.create()

  let[@inline] length () =
    U.Vector.length pending

  let[@inline] push (x : point) =
    U.Vector.push pending x

  let[@inline] elements () : point array =
    let xs = U.Vector.elements pending in
    U.Vector.clear pending;
    xs

end

let check () =
  (* TODO check consistency of the data structures *)
  let n = U.population() in
  assert (S.length() = n);
  assert (Parent.length() = n);
  ()

(* -------------------------------------------------------------------------- *)

(* The [fresh] functions correspond to [add] in Willsey et al.'s pseudo-code. *)

let[@inline] fresh () : point =
  let x = U.fresh() in
  S.push Structure.none;
  Parent.push();
  x

(* TODO [Structure.none] means "no structure",
        which is not the same as "known structure, with arity 0". *)
(* TODO [s] must be canonical, or we must make it canonical *)
let fresh' (s : structure) : point =
  assert (s <> Structure.none);
  (* There is no way of querying the hash set with the structure [s].
     To do so, we must first create a point [x] with structure [s].
     Then, we can query the hash set about [x]. *)
  let x = U.fresh() in
  S.push s;
  (* Query the hash set to determine whether a point with the same
     structure already exists. *)
  match H.find x with
  | x' ->
      assert (S.equal s (S.get x'));
      (* A point [x'] with the desired structure already exists.
         Undo the creation of [x], and return [x']. *)
      U.drop x;
      S.drop ();
      x'
  | exception Not_found ->
      (* No point with the desired structure exists. *)
      (* Record the existence of the new point [x] in the hash set. *)
      H.add_absent x;
      (* Record a parent link from every point that occurs in [s]
         to the new point [x]. *)
      Parent.push();
      Structure.iter (fun (child : point) -> Parent.add child x) s;
        (* TODO deduplicate if a child occurs several times? *)
      x

(* -------------------------------------------------------------------------- *)

(* [merge] in Willsey et al.'s pseudo-code. *)

let merge (x1 : point) (x2 : point) =
  if not (U.equiv x1 x2) then begin
    let x = U.union x1 x2 in
    (* TODO understand whether this union breaks the invariant of the
            hash set *)
    (* TODO should we immediately move the parent list of the defunct
            class to the surviving class? *)
    Pending.push x
  end

(* -------------------------------------------------------------------------- *)

(* [canonicalize] *)

let canonicalize (x : point) : point =
  let s = S.get x in
  let s = Structure.map U.find s in
  fresh' s

(* -------------------------------------------------------------------------- *)

(* [repair] *)

let repair (_x : point) : unit =
  (* TODO what do we do if [x] is not canonical?
          repair its representative? or skip it?
          either choice should be correct...
          when two classes are merged, the surviving representative
          is placed into the worklist. *)
  ()

(* -------------------------------------------------------------------------- *)

(* [rebuild] *)

let by_index (x1 : point) (x2 : point) =
  Int.compare (index x1) (index x2)

let rebuild () =
  while Pending.length() > 0 do
    (* Grab the current content of the worklist, emptying it. *)
    let xs = Pending.elements() in
    (* Map each point to its representative. *)
    ArrayExtra.transform U.find xs;
    (* Sort the points by index, so older points are processed first and
       younger points are processed last. This should allow us to proceed in a
       rough bottom-up manner, which is good, as it should lead to reduced
       total work. Naturally, this is only a heuristic; because the graph can
       be cyclic, we cannot expect to work in a perfect bottom-up manner, and
       because points can be merged by the union-find algorithm, the age of a
       point is not necessarily a good measure of the age of its equivalence
       class. *)
    Array.sort by_index xs;
    (* Because the array is now sorted, it is easy to detect and eliminate
       duplicate elements. This step is crucial, as it allows us to avoid
       repeated work. *)
    let n = ArrayExtra.compress U.equal xs in
    (* Now, repair each element in turn. *)
    for i = 0 to n - 1 do
      repair xs.(i)
    done
  done

(* -------------------------------------------------------------------------- *)

end (* Make *)

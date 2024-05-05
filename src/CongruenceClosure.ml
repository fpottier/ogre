(* Loosely inspired by Willsey et al.'s
   pseudo-code (POPL 2021, Figure 4). *)
(* Their [enode] is a structure,
   and their [eclass] or [eclass_id] or [id] is a point. *)
(* Their [hashcons] is a map of structures to points,
   whereas our hash set is just a set of points
   (where each point is implicitly indexed by its structure). *)
(* Their [eclass.parents] is a map of structures to points;
   it is not clear whether/how the parent maps are combined
   when two classes are merged.  *)

module type STRUCTURE = sig
  type 'a t
  val null    : 'a t
  val nonnull : 'a t -> bool
  val hash    : ('a -> int) -> ('a t -> int)
  val equal   : ('a -> 'a -> bool) -> ('a t -> 'a t -> bool)
  val iter    : ('a -> unit) -> 'a t -> unit
  val map     : ('a -> 'b) -> 'a t -> 'b t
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

(* TODO there is no way of enumerating the inhabitants of a class
        that carry some structure. Do we need this ability? *)

type structure =
  point Structure.t

let canonicalize (s : structure) : structure =
  Structure.map U.find s

module S = struct

  let structure =
    Vector.create Structure.null

  let[@inline] length () =
    Vector.length structure

  let[@inline] hash (s : structure) =
    Structure.hash index s

  let[@inline] equal (s1 : structure) (s2 : structure) =
    Structure.equal U.equal s1 s2

  let[@inline] get (x : point) : structure =
    Vector.get structure (index x)

  let[@inline] has_structure (x : point) : bool =
    Structure.nonnull (get x)

  let[@inline] set (x : point) (s : structure) =
    Vector.set structure (index x) s

  let canonicalize (x : point) =
    let s = get x in
    let s' = canonicalize s in
    assert (s' <> s);
    set x s'

  let[@inline] push (s : structure) =
    Vector.push structure s

  let[@inline] drop () =
    Vector.drop structure

end

(* The functions [V.hash] and [V.equal] do *not* use [U.find], so the notion
   of hashing and equivalence used by the hash set are not affected by unions.
   This is a key property: the invariants of the hash set could otherwise be
   broken (e.g., the set might suddenly contain two equivalent elements). *)

module V = struct

  type t =
    point

  let[@inline] hash (x : point) =
    S.hash (S.get x)

  let[@inline] equal (x1 : point) (x2 : point) =
    S.equal (S.get x1) (S.get x2)

end

(* Distinct points in an equivalence class may carry distinct structure.
   This is how we record that a single equivalence class can be associated
   with several different structures. We cannot forget about these points,
   even though most of them are not canonical.

   Every point that carries some structure is entered in the hash set. So
   we cannot expect the hash set to contain canonical points only, and we
   cannot expect [H.find] to produce a canonical point. *)

module H = struct

  include FlatHashSet.Make(V)

  let h : set =
    create()

  let[@inline] find (x : point) : point =
    find h x

  let[@inline] add (x : point) : bool =
    add h x

  let[@inline] add_absent (x : point) : unit =
    add_absent h x

  let[@inline] remove (x : point) : unit =
    let was_present = remove h x in
    assert (was_present)

end

(* TODO not clear whether the parent table maps points to parents
        or representative points (classes) to parents.
        - In the former case, how do we find all parents of a class?
          (Do we need to?)
        - In the latter case, must merge parent lists when classes are merged. *)

(* TODO also not clear whether the waiting queue [pending] is a list of
        points or a list of classes. We want it to be a list of classes
        (to eliminate duplicate work), but perhaps we need to do some
        work per-point? e.g., for each point that is no longer canonical,
        the parents must be repaired *)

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
  (* TODO invariant? every point that has some structure
          is in the hash set *)
  ()

(* -------------------------------------------------------------------------- *)

(* The [fresh] functions correspond to [add] in Willsey et al.'s pseudo-code. *)

let[@inline] fresh () : point =
  let x = U.fresh() in
  S.push Structure.null;
  Parent.push();
  x

(* TODO [Structure.none] means "no structure",
        which is not the same as "known structure, with arity 0". *)
(* TODO [s] must be canonical, or we must make it canonical *)
let fresh' (s : structure) : point =
  assert (Structure.nonnull s);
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

(* TODO
let canonicalize (x : point) : point =
  let s = S.get x in
  let s = canonicalize_structure s in
  fresh' s
 *)

(* -------------------------------------------------------------------------- *)

(* [repair] *)

let repair (x : point) : unit =
  (* TODO what do we do if [x] is not canonical?
          repair its representative? or skip it?
          either choice should be correct...
          when two classes are merged, the surviving representative
          is placed into the worklist. *)
  let x = U.find x in
  let parents = Parent.get x in

  parents |> List.iter (fun p ->
    (* [p] is a parent, so must have some structure. *)
    assert (S.has_structure p);
    (* Therefore, [p] must be in the hash set. *) (* TODO check this invariant *)
    (* Remove it from the hash set. *)
    H.remove p;
    (* The structure of this point must be non-canonical. *)
    (* Update its structure, in place. *)
    S.canonicalize p;
    (* Try to insert [p] again in the set. We may now discover
       that a point with this structure is already in the set. *)
    let was_inserted = H.add p in
    if not was_inserted then begin
      let p' = H.find p in
      (* TODO can we avoid [add/find] sequence? *)
      (* TODO should we merge [p] and [p'] here?
              careful: we want [p'] to be the survivor *)
      (* TODO then, do we want to deprive [p] of its structure, which is now redundant? *)
      ignore p'
    end
  );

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

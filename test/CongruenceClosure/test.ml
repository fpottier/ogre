open Monolith

module Structure = struct

  type 'a t =
  | None
  | Pair of 'a * 'a

  let none = None

  let hash hash s =
    match s with
    | None ->
        0
    | Pair (a1, a2) ->
        Hashtbl.hash (hash a1, hash a2)

  let equal equal s1 s2 =
    match s1, s2 with
    | None, None ->
        true
    | Pair (a1, b1), Pair (a2, b2) ->
        equal a1 a2 && equal b1 b2
    | None, Pair _
    | Pair _, None ->
        false

  let iter iter s =
    match s with
    | None ->
        ()
    | Pair (a, b) ->
        iter a; iter b

  let map map s =
    match s with
    | None ->
        None
    | Pair (a, b) ->
        Pair (map a, map b)

end

module R = struct
  include Reference.Make(Structure)()
  let pair s1 s2 = Structure.Pair (s1, s2)
end

module C = struct
  include Ogre.CongruenceClosure.Make(Structure)()
  let pair s1 s2 = Structure.Pair (s1, s2)
end

(* -------------------------------------------------------------------------- *)

(* We have one abstract type, namely [point]. *)

let point =
  declare_abstract_type ()

(* The type [point Structure.t] is also declared to Monolith
   as an abstract type. Its constructors, except [none],
   are presented to Monolith as operations. *)

let structure =
  declare_abstract_type ()

(* -------------------------------------------------------------------------- *)

(* Declare the operations. *)

let () =

  let spec = point ^> point ^> structure in
  declare "pair" spec R.pair C.pair;

  let spec = unit ^> point in
  declare "fresh" spec R.fresh C.fresh;

  let spec = structure ^> point in
  declare "fresh'" spec R.fresh' C.fresh';

  let spec = point ^> point ^> unit in
  declare "merge" spec R.merge C.merge;

  let spec = unit ^> unit in
  declare "check" spec R.check C.check;

  ()

(* -------------------------------------------------------------------------- *)

(* Start the engine! *)

let () =
  let fuel = 128 in
  main fuel

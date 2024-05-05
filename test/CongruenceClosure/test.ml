open Monolith

module Structure = struct

  type 'a t =
  | Null
  | Pair of 'a * 'a

  let null = Null

  let nonnull s =
    match s with
    | Null ->
        false
    | _ ->
        true

  let hash hash s =
    match s with
    | Null ->
        0
    | Pair (a1, a2) ->
        Hashtbl.hash (hash a1, hash a2)

  let equal equal s1 s2 =
    match s1, s2 with
    | Null, Null ->
        true
    | Pair (a1, b1), Pair (a2, b2) ->
        equal a1 a2 && equal b1 b2
    | Null, Pair _
    | Pair _, Null ->
        false

  let iter iter s =
    match s with
    | Null ->
        ()
    | Pair (a, b) ->
        iter a; iter b

  let map map s =
    match s with
    | Null ->
        Null
    | Pair (a, b) ->
        Pair (map a, map b)

end

(* -------------------------------------------------------------------------- *)

(* Because the candidate implementation has mutable internal state,
   it must created afresh in every test run. To do this, we wrap
   all of our initialization code in a function, which we pass to
   Monolith as the [prologue] function. *)

module Prologue () = struct

(* -------------------------------------------------------------------------- *)

(* The reference implementation and the candidate implementation. *)

module R = struct
  include Reference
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
   as an abstract type. Its constructors, except [null],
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
  declare "stabilize" spec R.stabilize C.stabilize;

  let spec = unit ^> unit in
  declare "check" spec R.check C.check;

  ()

(* -------------------------------------------------------------------------- *)

end (* Prologue *)

let prologue () =
  let module P = Prologue () in
  ()

(* -------------------------------------------------------------------------- *)

(* Start the engine! *)

let () =
  let fuel = 128 in
  main ~prologue fuel

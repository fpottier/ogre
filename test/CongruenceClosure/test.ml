open Monolith
module Structure = Testlib.DummyStructure

(* -------------------------------------------------------------------------- *)

(* Because the candidate implementation has mutable internal state,
   it must created afresh in every test run. To do this, we wrap
   all of our initialization code in a function, which we pass to
   Monolith as the [prologue] function. *)

module Prologue () = struct

(* -------------------------------------------------------------------------- *)

(* Print reproduction instructions. *)

let line c =
  dprintf "          %s;;\n" c

let () =
  line "module S = Testlib.DummyStructure";
  line "open Ogre.CongruenceClosure.Make(S)()";
  line "open S"

(* -------------------------------------------------------------------------- *)

(* The reference implementation and the candidate implementation. *)

module R = Reference

module C = Ogre.CongruenceClosure.Make(Structure)()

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

  let spec = point ^> structure in
  declare "single" spec Structure.single Structure.single;

  let spec = point ^> point ^> structure in
  declare "pair" spec Structure.pair Structure.pair;

  let spec = unit ^> point in
  declare "fresh" spec R.fresh C.fresh;

  let spec = structure ^> point in
  declare "construct" spec R.construct C.construct;

  let spec = point ^> point ^> unit in
  declare "equate" spec R.equate C.equate;

  let spec = point ^> point ^> bool in
  declare "equiv" spec R.equiv C.equiv;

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

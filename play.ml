(* dune utop *)
(* #use "play.ml" *)

(* @09: Failure in an instruction. *)
          #require "monolith";;
          module Sup = Monolith.Support;;
          module S = Testlib.DummyStructure;;
          open Ogre.CongruenceClosure.Make(S)();;
          open S;;
(* @01 *) let x0 = fresh ();;
(* @02 *) let x1 = pair x0 x0;;
(* @03 *) let x2 = fresh' x1;;
(* @04 *) let () = merge x0 x2;;
(* @05 *) let x3 = pair x2 x0;;
(* @06 *) let x4 = fresh' x3;;
(* @07 *) let x5 = fresh ();;
(* @08 *) let () = merge x5 x4;;
(* @09 *) let _ = stabilize ();;
(* @09: The exception File "src/CongruenceClosure.ml", line 345, characters 8-14: Assertion failed was raised. *)

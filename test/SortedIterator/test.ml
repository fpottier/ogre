open Monolith

(* We use integer values. *)

module R = Reference.Make(Int)
module C = Ogre.SortedIterator
module CI = C.Make(Int)

(* -------------------------------------------------------------------------- *)

(* We have one abstract type, namely [iterator]. *)

let iterator =
  declare_abstract_type ()

(* We view [iterator array] -- which represents an array of separate
   iterators -- as another abstract data type. We define several
   construction functions for it. *)

let iterator_array =
  declare_abstract_type ()

let nonempty (a : _ array) =
  Array.length a > 0

(* We draw random integer keys. *)

let value =
  semi_open_interval 0 32

(* We know how to construct increasing arrays of keys. *)

let sorted_value_array =
  constructible @@ fun () ->
    (* Generate an array with random length and content. *)
    let a = Gen.(array (int 10) (semi_open_interval 0 32)) () in
    (* Sort and eliminate duplicate elements. *)
    Array.sort Int.compare a;
    let n = Ogre.ArrayExtra.compress Int.equal a in
    let a = Array.sub a 0 n in
    (* Return the array as well as a printed representation. *)
    a,
    document Print.(array int a)

(* The fact that an iterator is unfinished or unowned
   is a precondition of some functions. *)

let unfinished =
  R.unfinished

let unowned =
  R.unowned

(* [future it key] holds if the call [seek it key] is permitted,
   that is, if either [it] is finished or [get it <= key] holds. *)

let future it key =
  R.finished it || Int.compare (R.get it) key <= 0

(* -------------------------------------------------------------------------- *)

(* Declare the operations. *)

let () =

  let spec = (unfinished % (unowned % iterator)) ^> value in
  declare "get" spec R.get C._get;

  let spec = (unfinished % (unowned % iterator)) ^> unit in
  declare "move" spec R.move C._move;

  let spec = (unowned % iterator) ^>> fun it -> (future it % value) ^> unit in
  declare "seek" spec R.seek C._seek;

  let spec = (unowned % iterator) ^> bool in
  declare "finished" spec R.finished C._finished;

  let spec = unit ^> iterator in
  declare "empty" spec R.empty (fun () -> CI.empty);

  let spec = value ^> iterator in
  declare "singleton" spec R.singleton CI.singleton;

  let spec = sorted_value_array ^> iterator in
  declare "of_sorted_array" spec R.of_sorted_array CI.of_sorted_array;

  let spec = (nonempty % (R.unowned_array % iterator_array)) ^> iterator in
  declare "intersect" spec R.intersect CI.intersect;

  (* To test the candidate function [foreach_intersect], we compose it with
     [elements], which produces a list. *)
  let spec = (nonempty % (R.unowned_array % iterator_array)) ^> list value in
  declare "(fun its -> elements (foreach_intersect its))" spec
    (fun its -> R.elements (R.intersect its))
    (fun its -> C.elements (CI.foreach_intersect its));

  (* Artificial constrution functions for arrays of unowned, separate iterators. *)

  (* We provide the empty array (a constant) and a construction function [cons].
     This lets us build iterator arrays of arbitrary length. *)

  let module A = struct

    let cons x xs =
      Array.init (1 + Array.length xs) @@ fun i ->
        if i = 0 then x else xs.(i-1)

  end in

  let spec = iterator_array in
  declare "[||]" spec [||] [||];

  let spec = iterator ^>> fun it -> (R.may_cons it % iterator_array) ^> iterator_array in
  declare "cons" spec A.cons A.cons;

  ()

(* -------------------------------------------------------------------------- *)

(* Start the engine! *)

let () =
  let fuel = 16 in
  let line c =
    dprintf "          %s\n" c
  in
  let prologue () =
    line "let cons x xs =";
    line "  Array.init (1 + Array.length xs) @@ fun i ->";
    line "  if i = 0 then x else xs.(i-1);;";
    line "open Ogre.SortedIterator;;";
    line "open Make(Int);;";
  in
  main ~prologue fuel

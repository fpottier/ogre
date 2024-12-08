(* A reference implementation of congruence closure. *)

(* This code uses the library [grenier.congre] by Frédéric Bour. *)

module G = Congre

(* We create a single instance of Grenier's congruence closure data
   structure. *)

let g =
  G.make()

let fresh () =
  G.fresh g ()

(* Frédéric's library offers a fixed term structure: there is just one
   term constructor, namely, a binary application constructor [@]. *)

(* We want to simulate the following dummy structure, which is defined
   by the module [Testlib.DummyStructure]:

   type 'a t =
   | Null
   | Single of 'a
   | Pair of 'a * 'a

   Therefore we allocate three special nodes [null], [single], and [pair],
   and we simulate the desired structure in terms of applications of [@]
   to these nodes. *)

let null, single, pair =
  fresh(), fresh(), fresh()

let app f x =
  let y = fresh() in
  G.assume_application f x ~equal:y;
  y

let construct s =
  match s with
  | Testlib.DummyStructure.Null ->
      null
  | Testlib.DummyStructure.Single x ->
      app single x
  | Testlib.DummyStructure.Pair (x, y) ->
      app (app pair x) y

let equate =
  G.assume_equal

let equiv =
  G.same

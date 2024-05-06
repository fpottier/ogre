open Printf

(* This module serves as an argument to [CongruenceClosure.Make]
   during testing. *)

type 'a t =
| Null
| Pair of 'a * 'a

let pair s1 s2 =
  Pair (s1, s2)

let null =
  Null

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

let show show s =
  match s with
  | Null ->
      "Null"
  | Pair (a, b) ->
      sprintf "Pair (%s, %s)" (show a) (show b)

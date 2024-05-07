open Printf

(* This module serves as an argument to [CongruenceClosure.Make]
   during testing. *)

type 'a t =
| Null
| Single of 'a
| Pair of 'a * 'a

let single s =
  Single s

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

let equal equal s1 s2 =
  match s1, s2 with
  | Null, Null ->
      true
  | Single a1, Single a2 ->
      equal a1 a2
  | Pair (a1, b1), Pair (a2, b2) ->
      equal a1 a2 && equal b1 b2
  | _, _ ->
      false

let iter iter s =
  match s with
  | Null ->
      ()
  | Single a ->
      iter a
  | Pair (a, b) ->
      iter a; iter b

let map map s =
  match s with
  | Null ->
      Null
  | Single a ->
      Single (map a)
  | Pair (a, b) ->
      Pair (map a, map b)

let hash hash s =
  Hashtbl.hash (map hash s)

let show show s =
  match s with
  | Null ->
      sprintf "Null"
  | Single a ->
      sprintf "Single %s" (show a)
  | Pair (a, b) ->
      sprintf "Pair (%s, %s)" (show a) (show b)

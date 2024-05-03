(* A reference implementation of congruence closure. *)

(* This is a dummy implementation: it does nothing.
   Thus, cannot test whether the candidate implementation
   is correct; we only test whether it crashes. *)

module type STRUCTURE = sig
  type 'a t
  val none  : 'a t
  val hash : ('a -> int) -> 'a t -> int
  val equal : ('a -> 'a -> bool) -> 'a t -> 'a t -> bool
end

module Make (Structure : STRUCTURE) () = struct

  type point =
    unit

  let none : point Structure.t =
    Structure.none

  let fresh () =
    ()

  let fresh' _ =
    ()

  let merge () () =
    ()

  let check () =
    ()

end

module type STRUCTURE = sig
  type 'a t
  val none  : 'a t
  val hash : ('a -> int) -> 'a t -> int
  val equal : ('a -> 'a -> bool) -> 'a t -> 'a t -> bool
  val iter  : ('a -> unit) -> 'a t -> unit
end

module Make (Structure : STRUCTURE) () : sig

  type point

  type structure =
    point Structure.t

  val fresh : unit -> point
  val fresh' : structure -> point

  val check : unit -> unit

end

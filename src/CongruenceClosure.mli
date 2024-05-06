module type STRUCTURE = sig
  type 'a t
  val null    : 'a t
  val nonnull : 'a t -> bool
  val hash    : ('a -> int) -> ('a t -> int)
  val equal   : ('a -> 'a -> bool) -> ('a t -> 'a t -> bool)
  val iter    : ('a -> unit) -> 'a t -> unit
  val map     : ('a -> 'b) -> 'a t -> 'b t
  val show    : ('a -> string) -> 'a t -> string
end

module Make (Structure : STRUCTURE) () : sig

  type point

  type structure =
    point Structure.t

  val equiv : point -> point -> bool

  val fresh : unit -> point
  val fresh' : structure -> point

  val merge : point -> point -> unit
  val stabilize : unit -> unit

end

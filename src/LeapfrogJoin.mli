module Make (E : sig
  type t
  val compare : t -> t -> int
end)
: sig

type key =
  E.t

type iterator = <
  get      : key ;
  move     : unit;
  seek     : key -> unit;
  finished : bool;
>

val join : iterator array -> iterator

end

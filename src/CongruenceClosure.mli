(**The congruence closure algorithm is parameterized over the structure of
   terms.

   This information determines what function symbols exist as well as the
   arity of each function symbol. It is usually known as a "first-order
   signature".

   Here, it is represented in an abstract away as a parameterized type ['a t].
   A value of type ['a t] can be thought of as a tree of depth 1 whose root
   carries a certain function symbol and whose leaves have type ['a].

   As a special case, we require the type ['a t] to contain a special value
   [null], which represents the absence of a tree. (It does not represent an
   ordinary tree with zero leaves.) Thus, the type ['a t] effectively
   represents an optional structure. This lets us remove the need to work with
   values of type ['a t option]. *)
module type STRUCTURE = sig

  (**A value of type ['a t] represents an optional tree of depth 1, whose
     leaves have type ['a]. *)
  type 'a t

  (**The special value [null] represents the absence of a tree. *)
  val null    : 'a t

  (**[nonnull s] determines whether the structure [s] is not [null]. *)
  val nonnull : 'a t -> bool

  (**[equal equal s1 s2] determines whether the structures [s1] and [s2] are equal.
     The parameter [equal] is used to compare leaves. *)
  val equal   : ('a -> 'a -> bool) -> ('a t -> 'a t -> bool)

  (**[hash hash s] computes a hash code for the structure [s]. The parameter
     [hash] is used to compute a hash code for each of the leaves. *)
  val hash    : ('a -> int) -> ('a t -> int)

  (**[iter iter s] applies the function [iter] successively to each leaf of
     the structure [s]. *)
  val iter    : ('a -> unit) -> 'a t -> unit

  (**[map map s] transforms the structure [s] by applying the transformation
     [map] to each leaf. *)
  val map     : ('a -> 'b) -> 'a t -> 'b t

  (**[show show s] converts the structure [s] to a human-readable string.
     The parameter [show] is used to convert the leaves. *)
  val show    : ('a -> string) -> 'a t -> string

end

module Make (Structure : STRUCTURE) () : sig

  (**A point can be thought of as a variable. *)
  type point

  (**A structure is a term of depth 1 whose leaves are points. *)
  type structure =
    point Structure.t

  (**[fresh()] creates a new point. This point carries no structure:
     that is, no equality about it is known. *)
  val fresh : unit -> point

  (**[construct s] returns a point whose structure is [s] or equivalent to
     [s]. This may be a new point; this may also be a pre-existing point, if
     a point with the desired structure already exists. The structure [s]
     must be nonnull. *)
  val construct : structure -> point

  val merge : point -> point -> unit
  val stabilize : unit -> unit

  val equiv : point -> point -> bool

end

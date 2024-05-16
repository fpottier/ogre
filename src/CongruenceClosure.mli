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

(**[Make(Structure)()] creates a fresh instance of the congruence closure
   algorithm. This instance has mutable internal state. *)
module Make (Structure : STRUCTURE) () : sig

  (**A point can be thought of as a variable [x]. *)
  type point

  (**A structure is a term of depth 1 whose leaves are points.
     Examples of structures are [f(x)] and [g(x, y)]. *)
  type structure =
    point Structure.t

  (**[fresh()] creates a new point. This point carries no structure:
     that is, no equality about it is known. *)
  val fresh : unit -> point

  (**[construct s] returns a point [x] whose structure is [s] or equivalent
     to [s]. In other words, it returns a point [x] such that the equation
     [x = s] holds. This may be a new point or a pre-existing point: indeed,
     a point with the desired structure may already exist. The structure [s]
     must be nonnull. *)
  val construct : structure -> point

  (**[equate x y] imposes the equation [x = y]. *)
  val equate : point -> point -> unit

  (**[equiv x y] determines whether the equation [x = y] follows from the
     equations imposed by previous calls to [construct] and [equate]. In
     other words, it determines whether [x] and [y] are related by the least
     congruence relation that includes these equations. *)
  val equiv : point -> point -> bool

end

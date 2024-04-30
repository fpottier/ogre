(**This module implements a hash set as a flat array, using linear probing. *)

(**The values that the user wishes to store in the set must be equipped with a
   hash function and with an equivalence test. The hash function must respect
   this equivalence: that is, if the values [x] and [y] are equivalent then
   [f x = f y] must hold. *)
module Make (V : sig
  type t
  val hash  : t -> int
  val equal : t -> t -> bool
end) : sig

  (**The type of the values contained in a set. *)
  type value = V.t

  (**The type of sets. *)
  type set

  (**[create()] creates a fresh empty set. *)
  val create : unit -> set

  (**[mem s x] determines whether the value [x], or some value that is
     equivalent to [x], is a member of the set [s]. *)
  val mem : set -> value -> bool

  (**[find s x] determines whether some value [y] that is equivalent
     to [x] is a member of the set [s]. If so, [y] is returned.
     Otherwise, [Not_found] is raised. *)
  val find : set -> value -> value

  (**[add s x] inserts the value [x] into the set [s]. If [x] is already a
     member of [s], this call has no effect. The Boolean result indicates
     whether [x] was effectively added to the set, that is, whether [x] was
     initially absent. *)
  val add : set -> value -> bool

  (**[add_absent s x] inserts the value [x] into the set [s]. [x] must not
     already be a member of [s]. No result is returned. *)
  val add_absent : set -> value -> unit

  (**[remove s x] removes the value [x] from the set [s]. If [x] is not a
     member of [s], this call has no effect. The Boolean result indicates
     whether [x] was effectively removed from the set, that is, whether [x]
     was initially present. *)
  val remove : set -> value -> bool

  type population = int

  (**[population s] returns the number of inhabitants of the set [s]. *)
  val population : set -> population

  (**[cleanup s] cleans up the internal representation of the set by freeing
     the space occupied by any previously removed values. If many values
     have been recently removed from the set, this can free up some space
     and delay the need to grow the set's internal data array. *)
  val cleanup : set -> unit

  (**[statistics s] returns a string of information about the population,
     capacity and occupancy of the set [s]. *)
  val statistics : set -> string

  (**In debug builds, [check s] checks that the set's internal invariant
     holds. In release builds, [check s] has no effect. *)
  val check : set -> unit

end

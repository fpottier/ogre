(**A type [element] equipped with a default value. *)
module type DEFAULT = sig
  type element
  val default : element
end

(**A type [element] equipped with a monomorphic array creation function.
   This function does not require a default element. *)
module type CREATOR = sig
  type element
  val create : int -> element array
end

(**If a default element is given, then an array creation function can be
   defined. The type [element] is arbitrary. This is safe OCaml code. *)
module Default (D : DEFAULT)
: CREATOR with type element = D.element

(**At type [int], if a default element is given, then an array creation
   function can be defined in such a way that the resulting arrays are not
   scanned by the garbage collector (GC). The resulting arrays must not be
   passed to OCaml's polymorphic operations, such as equality, comparison,
   hashing, and so on. This code involves low-level knowledge and an unsafe
   type cast; use at your own risk. *)
module UnscannedInt (D : DEFAULT with type element = int)
: CREATOR with type element = D.element

(**At type [int], if a default element is given, then an array creation
   function can be defined in such a way that the resulting arrays are not
   scanned by the garbage collector (GC) and not initialized. The resulting
   arrays must not be passed to OCaml's polymorphic operations, such as
   equality, comparison, hashing, and so on. Furthermore, the user must ensure
   that every array slot is initialized (overwritten) before it is ever read.
   Reading a value out of an uninitialized slot is unsafe. This code is very
   much unsafe; use at your own risk. *)
module UnscannedUninitializedInt
: CREATOR with type element = int

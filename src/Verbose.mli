(**[verbose] determines whether debugging messages should be emitted. *)
val verbose :  bool

(**[say format ...] is a [printf]-like function. It is used to emit debugging
   messages. It has no effect if [verbose] is false.

   Unfortunately, because OCaml is call-by-value, the compiler is in general
   unable to erase a call of the form [ifprintf format ...]. Therefore, the
   correct way to use [say] is to write [if verbose then say ...]. *)
val say : ('a, out_channel, unit) format -> 'a

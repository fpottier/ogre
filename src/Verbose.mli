(**[say format ...] is a [printf]-like function. It is used to emit
   debugging messages. *)
val say : ('a, out_channel, unit) format -> 'a

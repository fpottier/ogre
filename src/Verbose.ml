(* The flag [verbose] is normally set to [false], but can be manually set to
   [true] while debugging. *)

let verbose =
  false

(* The function [say] behaves like [eprintf] when [verbose] is set and has no
   effect when [verbose] is unset. *)

open Printf

let[@inline] say format =
  if verbose then fprintf stderr format else ifprintf stderr format

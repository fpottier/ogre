(**[separated iter show sep c] shows the elements of the collection [c],
   separated with the separator [sep]. The user-supplied function [iter]
   must allow iterating over the collection; the user-supplied function
   [show] must allow showing one element. *)
val separated :
  (* iter *) (('element -> unit) -> 'collection -> unit) ->
  (* show *) ('element -> string) ->
  (*  sep *) string ->
  'collection -> string

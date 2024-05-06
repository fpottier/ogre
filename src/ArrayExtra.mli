(**[transform f a] applies the transformation [f] to every element of the
   array [a], in turn, from left to right. *)
val transform : ('a -> 'a) -> 'a array -> unit

(**[compress equal a] compresses the array [a], in place, so as to remove
   adjacent duplicate elements. It returns the number of unique elements that
   were found; these elements now form an initial segment of the array [a].
   The function [equal] is used to test elements for equality. *)
val compress : ('a -> 'a -> bool) -> 'a array -> int

(**[has_adjacent_duplicates equal a] determines whether the array [a] has two
   adjacent duplicate elements. The function [equal] is used to test elements
   for equality. The array [a] is unaffected. *)
val has_adjacent_duplicates : ('a -> 'a -> bool) -> 'a array -> bool

(**[has_duplicates compare a] determines whether the array [a] has duplicate
   elements (which are not necessarily adjacent). As a side effect, the array
   is sorted. The function [compare] is used to compare elements.  *)
val has_duplicates : ('a -> 'a -> int) -> 'a array -> bool
